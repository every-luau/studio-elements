--[=[
	@class CardTitle

	A `Card`'s heading - thin `Label` wrapper defaulting to a larger size;
	`Label`'s own size->weight scaling already lands on SemiBold at that
	size, matching shadcn's `text-2xl font-semibold` without duplicating the
	weight logic.
]=]

const CommonProps = require("@config/CommonProps")
const Theme = require("@config/Theme")

const Label = require("@components/Label")
const resolveColorPreset = require("@utils/resolveColorPreset")

const TITLE_TEXT_SIZE = 20

--[=[
	@interface Props
	@within CardTitle
	.Text CommonProps.UsedAs<string>?
	.TextSize CommonProps.UsedAs<number>?
	.TextColor CommonProps.UsedAs<Color3 | resolveColorPreset.ColorPreset>?
	.Theme Theme.Palette?

	Extends `CommonProps.CommonProps`. `TextSize` defaults to 20 (shadcn's
	`text-2xl`, scaled down to this library's density).
]=]
export type Props = CommonProps.CommonProps & {
	Text: CommonProps.UsedAs<string>?,
	TextSize: CommonProps.UsedAs<number>?,
	TextColor: CommonProps.UsedAs<Color3 | resolveColorPreset.ColorPreset>?,
	Theme: Theme.Palette?,
}

--[=[
	@within CardTitle

	@param props CardTitle.Props
	@return TextLabel
]=]
local function CardTitle(props: Props)
	return Label({
		Name = props.Name or "CardTitle",
		Size = props.Size,
		Position = props.Position,
		AnchorPoint = props.AnchorPoint,
		LayoutOrder = props.LayoutOrder,
		Visible = props.Visible,
		ZIndex = props.ZIndex,
		Text = props.Text,
		TextSize = props.TextSize or TITLE_TEXT_SIZE,
		TextColor = props.TextColor,
		Theme = props.Theme,
	})
end

return CardTitle
