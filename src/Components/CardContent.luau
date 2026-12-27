--[=[
	@class CardContent

	Padded vertical stack for a `Card`'s main body. Padded on all four sides
	(unlike shadcn's `CardContent`, which is `pt-0` and relies on a
	preceding `CardHeader` to supply the top gap) - sections in this library
	need to compose in any combination (`CardContent` alone, `CardContent` +
	`CardFooter` with no header, etc.), so each one pads itself fully
	regardless of what, if anything, comes before or after it.
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")

const resolveProp = require("@utils/resolveProp")

const create = fluid.create

--[=[
	@interface Props
	@within CardContent

	Extends `CommonProps.CommonProps`. No theme-specific styling of its own -
	background/border live on the parent `Card`.
]=]
export type Props = CommonProps.CommonProps

--[=[
	@within CardContent

	@param props CardContent.Props
	@return Frame
]=]
local function CardContent(props: Props)
	return create("Frame")({
		Name = props.Name or "CardContent",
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

return CardContent
