--[=[
	@class CardDescription

	A `Card`'s supporting text - thin `Label` wrapper defaulting to the
	library's base text size in the "Muted" color, same treatment `Button`
	gives its own `Description` sub-label.
]=]

const CommonProps = require("@config/CommonProps")
const Theme = require("@config/Theme")

const Label = require("@components/Label")

--[=[
	@interface Props
	@within CardDescription
	.Text CommonProps.UsedAs<string>?
	.TextSize CommonProps.UsedAs<number>?
	.Theme Theme.Palette?

	Extends `CommonProps.CommonProps`. `TextColor` is fixed to "Muted" -
	unlike `Label`, this isn't a caller-facing knob, since a description
	that isn't muted defeats the point of the sub-component.
]=]
export type Props = CommonProps.CommonProps & {
	Text: CommonProps.UsedAs<string>?,
	TextSize: CommonProps.UsedAs<number>?,
	Theme: Theme.Palette?,
}

--[=[
	@within CardDescription

	@param props CardDescription.Props
	@return TextLabel
]=]
local function CardDescription(props: Props)
	return Label({
		Name = props.Name or "CardDescription",
		Size = props.Size,
		Position = props.Position,
		AnchorPoint = props.AnchorPoint,
		LayoutOrder = props.LayoutOrder,
		Visible = props.Visible,
		ZIndex = props.ZIndex,
		Text = props.Text,
		TextSize = props.TextSize,
		TextWrapped = true,
		TextColor = "Muted",
		Theme = props.Theme,
	})
end

return CardDescription
