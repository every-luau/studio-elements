--[=[
	@class Alert

	A message that stays in the panel, in the color of what it says: a tip, a success,
	a warning or an error.

	```luau
	Alert({
		Variant = "Warning",
		Text = "Nothing is selected",
		Description = "Select a model in the Explorer first.",
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Theme = require("@config/Theme")

const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const corner = require("@utils/corner")
const layoutProps = require("@utils/layoutProps")
const resolveColorPreset = require("@utils/resolveColorPreset")
const resolveIcon = require("@utils/resolveIcon")

const Icon = require("@components/Icon")
const IconButton = require("@components/IconButton")
const Text = require("@components/Text")

const create = fluid.create

const PADDING = 10
const ICON_SIZE = 16
const CLOSE_SIZE = 18
const FILL = 0.9
const BORDER = 0.6

--[=[
	@type Variant "Info" | "Success" | "Warning" | "Error"
	@within Alert
]=]
export type Variant = "Info" | "Success" | "Warning" | "Error"

const STYLES: {
	[Variant]: { Color: resolveColorPreset.ColorPreset, Icon: string },
} = {
	Info = { Color = "Accent", Icon = "circle-i" },
	Success = { Color = "Success", Icon = "circle-check" },
	Warning = { Color = "Warning", Icon = "triangle-exclamation" },
	Error = { Color = "Error", Icon = "circle-x" },
}

--[=[
	@interface Props
	@within Alert
	.Text CommonProps.UsedAs<string>
	.Description CommonProps.UsedAs<string>?
	.Variant Variant?
	.Icon resolveIcon.IconLike?
	.Dismissed (() -> ())?
	.Theme Theme.Palette?

	`Variant` defaults to "Info". With `Dismissed` a cross shows on the right.
]=]
export type Props = CommonProps.CommonProps & {
	Text: CommonProps.UsedAs<string>,
	Description: CommonProps.UsedAs<string>?,
	Variant: Variant?,
	Icon: resolveIcon.IconLike?,
	Dismissed: (() -> ())?,
	Theme: Theme.Palette?,
}

--[=[
	@within Alert

	@param props Alert.Props
	@return Frame
]=]
local function Alert(props: Props)
	local palette = usePalette(props.Theme)
	local style = STYLES[props.Variant or "Info"] or STYLES.Info

	local function getColor(): Color3
		return resolveColorPreset(palette(), style.Color)
	end

	return create("Frame")({
		layoutProps(props, "Alert", UDim2.fromScale(1, 0)),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = getColor,
		BackgroundTransparency = FILL,
		BorderSizePixel = 0,
		corner(),
		create("UIStroke")({
			Color = getColor,
			Transparency = BORDER,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		create("UIPadding")({
			PaddingLeft = UDim.new(0, PADDING),
			PaddingRight = UDim.new(0, PADDING),
			PaddingTop = UDim.new(0, PADDING - 2),
			PaddingBottom = UDim.new(0, PADDING - 2),
		}),
		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, Constants.Spacing),
		}),
		Icon({
			LayoutOrder = 1,
			Icon = props.Icon or style.Icon,
			IconSize = ICON_SIZE,
			Color = getColor,
			Theme = props.Theme,
		}),
		create("Frame")({
			Name = "Body",
			LayoutOrder = 2,
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			create("UIFlexItem")({ FlexMode = Enum.UIFlexMode.Fill }),
			create("UIListLayout")({ SortOrder = Enum.SortOrder.LayoutOrder }),
			Text({
				LayoutOrder = 1,
				Text = props.Text,
				Variant = "Strong",
				Theme = props.Theme,
			}),
			if props.Description then Text({
					LayoutOrder = 2,
					Text = props.Description,
					Variant = "Muted",
					Theme = props.Theme,
				})
				else nil,
		}),
		if props.Dismissed then IconButton(
				{
					LayoutOrder = 3,
					Size = UDim2.fromOffset(CLOSE_SIZE, CLOSE_SIZE),
					Icon = "x",
					Activated = props.Dismissed,
					Theme = props.Theme,
				} :: any
			)
			else nil,
		childrenOf(props),
	})
end

return Alert
