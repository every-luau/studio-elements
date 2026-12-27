--[=[
	@class Text

	A paragraph. `Variant` picks the size, the weight and the color that go together,
	in both themes, and the text wraps in the width it has. For a title, see `Header`.

	```luau
	Text({ Text = "Moves the selection to the ground." })
	Text({ Text = "Hold Shift to go faster.", Variant = "Caption" })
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

const Label = require("@components/Label")

const create = fluid.create

const QUOTE_BAR = 2
const QUOTE_INSET = 10
const CODE_PADDING_X = 5
const CODE_PADDING_Y = 1

--[=[
	@type Variant "Body" | "Lead" | "Strong" | "Muted" | "Caption" | "Code" | "Quote"
	@within Text

	- `Body`: the text of a panel
	- `Lead`: the sentence under a big title
	- `Strong`: a small title, or the name of a group
	- `Muted` and `Caption`: help, and smaller help
	- `Code`: a name or a value, in a small box
	- `Quote`: a remark, with a bar on its left
]=]
export type Variant = "Body" | "Lead" | "Strong" | "Muted" | "Caption" | "Code" | "Quote"

type Style = {
	Size: number,
	Color: resolveColorPreset.ColorPreset,
	Weight: Enum.FontWeight,
}

const STYLES: { [Variant]: Style } = {
	Body = { Size = 14, Color = "Title", Weight = Enum.FontWeight.Regular },
	Lead = { Size = 17, Color = "Muted", Weight = Enum.FontWeight.Regular },
	Strong = { Size = 14, Color = "Title", Weight = Enum.FontWeight.SemiBold },
	Muted = { Size = 14, Color = "Muted", Weight = Enum.FontWeight.Regular },
	Caption = { Size = 12, Color = "Muted", Weight = Enum.FontWeight.Regular },
	Code = { Size = 13, Color = "Title", Weight = Enum.FontWeight.Regular },
	Quote = { Size = 14, Color = "Muted", Weight = Enum.FontWeight.Regular },
}

--[=[
	@interface Props
	@within Text
	.Text CommonProps.UsedAs<string>
	.Variant Variant?
	.Color CommonProps.UsedAs<Color3 | resolveColorPreset.ColorPreset>?
	.RichText boolean?
	.TextXAlignment Enum.TextXAlignment?
	.Theme Theme.Palette?

	`Variant` defaults to "Body". `Color` replaces its color: "Success", "Warning" and
	"Error" follow the theme.
]=]
export type Props = CommonProps.CommonProps & {
	Text: CommonProps.UsedAs<string>,
	Variant: Variant?,
	Color: CommonProps.UsedAs<Color3 | resolveColorPreset.ColorPreset>?,
	RichText: boolean?,
	TextXAlignment: Enum.TextXAlignment?,
	Theme: Theme.Palette?,
}

--[=[
	@within Text

	@param props Text.Props
	@return Frame
]=]
local function Text(props: Props)
	local palette = usePalette(props.Theme)
	local variant: Variant = props.Variant or "Body"
	local style = STYLES[variant] or STYLES.Body
	local isCode = variant == "Code"

	local width = if isCode then UDim2.new() else UDim2.fromScale(1, 0)
	local automaticSize = if isCode then Enum.AutomaticSize.XY else Enum.AutomaticSize.Y

	local function Content()
		return Label({
			Name = "Text",
			Size = width,
			AutomaticSize = automaticSize,
			Text = props.Text,
			TextSize = style.Size,
			TextColor = props.Color or style.Color,
			TextWrapped = not isCode,
			TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left,
			Font = if isCode then Constants.MonoFont else nil,
			FontWeight = style.Weight,
			RichText = props.RichText,
			Theme = props.Theme,
		})
	end

	return create("Frame")({
		layoutProps(props, "Text", width),
		AutomaticSize = automaticSize,
		BackgroundColor3 = function()
			return palette().SurfaceHover
		end,
		BackgroundTransparency = if isCode then 0 else 1,
		BorderSizePixel = 0,
		if isCode then corner() else nil,
		if isCode then create("UIPadding")({
				PaddingLeft = UDim.new(0, CODE_PADDING_X),
				PaddingRight = UDim.new(0, CODE_PADDING_X),
				PaddingTop = UDim.new(0, CODE_PADDING_Y),
				PaddingBottom = UDim.new(0, CODE_PADDING_Y),
			})
			else nil,
		if variant == "Quote" then create("Frame")({
				Name = "Quote",
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				create("UIPadding")({ PaddingLeft = UDim.new(0, QUOTE_INSET) }),
				create("Frame")({
					Name = "Bar",
					Position = UDim2.fromOffset(-QUOTE_INSET, 0),
					Size = UDim2.new(0, QUOTE_BAR, 1, 0),
					BackgroundColor3 = function()
						return palette().Border
					end,
					BorderSizePixel = 0,
				}),
				Content(),
			})
			else Content(),
		childrenOf(props),
	})
end

return Text
