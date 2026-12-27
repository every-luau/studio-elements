--[=[
	@class Label

	Plain themed text. Font/size default to `Constants.Font`/`TextSize` so it
	matches every other text surface in this library unless overridden.
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Theme = require("@config/Theme")

const usePalette = require("@hooks/usePalette")
const resolveColorPreset = require("@utils/resolveColorPreset")
const resolveProp = require("@utils/resolveProp")

export type ColorPreset = resolveColorPreset.ColorPreset

const WEIGHT_BREAKPOINTS: { { size: number, weight: Enum.FontWeight } } = {
	{ size = 40, weight = Enum.FontWeight.ExtraBold },
	{ size = 28, weight = Enum.FontWeight.Bold },
	{ size = 20, weight = Enum.FontWeight.SemiBold },
	{ size = 16, weight = Enum.FontWeight.Medium },
	{ size = 12, weight = Enum.FontWeight.Regular },
	{ size = 6, weight = Enum.FontWeight.Light },
	{ size = 0, weight = Enum.FontWeight.ExtraLight },
}

local function weightForSize(size: number): Enum.FontWeight
	for _, breakpoint in WEIGHT_BREAKPOINTS do
		if size >= breakpoint.size then
			return breakpoint.weight
		end
	end

	return Constants.FontWeight
end

--[=[
	@interface Props
	@within Label
	.Text CommonProps.UsedAs<string>?
	.TextSize CommonProps.UsedAs<number>?
	.RichText CommonProps.UsedAs<boolean>?
	.TextWrapped CommonProps.UsedAs<boolean>?
	.Font CommonProps.UsedAs<Enum.Font>?
	.FontWeight CommonProps.UsedAs<Enum.FontWeight>?
	.AutomaticSize CommonProps.UsedAs<Enum.AutomaticSize>?
	.TextXAlignment CommonProps.UsedAs<Enum.TextXAlignment>?
	.TextYAlignment CommonProps.UsedAs<Enum.TextYAlignment>?
	.TextTruncate CommonProps.UsedAs<Enum.TextTruncate>?
	.TextTransparency CommonProps.UsedAs<number>?
	.TextColor CommonProps.UsedAs<Color3 | ColorPreset>?
	.Theme Theme.Palette?

	Extends `CommonProps.CommonProps`. `TextColor` accepts either a raw
	`Color3` or one of the semantic presets ("Title", "Muted", "Accent",
	"Warning", "Error"), resolved against the active palette - defaults to
	"Title". `Font` picks the family (defaults to `Constants.Font`); `Font`
	and `FontWeight` together build the `FontFace` actually applied, since
	an `Enum.Font` family on its own has no separate weight axis. Leaving
	`FontWeight` unset doesn't just default to `Constants.FontWeight` - it
	scales with `TextSize` instead (bigger text reads more like a heading,
	so it gets heavier automatically; see WEIGHT_BREAKPOINTS), and only
	falls back to `Constants.FontWeight` below the smallest breakpoint.
	`Theme` forces a specific palette instead of reading the ambient Studio
	theme, same as `Background`.
]=]
export type Props = CommonProps.CommonProps & {
	Text: CommonProps.UsedAs<string>?,
	TextSize: CommonProps.UsedAs<number>?,
	RichText: CommonProps.UsedAs<boolean>?,
	TextWrapped: CommonProps.UsedAs<boolean>?,
	Font: CommonProps.UsedAs<Enum.Font>?,
	FontWeight: CommonProps.UsedAs<Enum.FontWeight>?,
	AutomaticSize: CommonProps.UsedAs<Enum.AutomaticSize>?,
	TextXAlignment: CommonProps.UsedAs<Enum.TextXAlignment>?,
	TextYAlignment: CommonProps.UsedAs<Enum.TextYAlignment>?,
	TextTruncate: CommonProps.UsedAs<Enum.TextTruncate>?,
	TextTransparency: CommonProps.UsedAs<number>?,
	TextColor: CommonProps.UsedAs<Color3 | ColorPreset>?,
	Theme: Theme.Palette?,
}

const create = fluid.create

--[=[
	@within Label

	@param props Label.Props
	@return TextLabel
]=]
local function Label(props: Props)
	local palette = usePalette(props.Theme)

	local textColor = resolveProp(props.TextColor)
	local font = resolveProp(props.Font)
	local fontWeight = resolveProp(props.FontWeight)
	local textSize = resolveProp(props.TextSize)

	return create("TextLabel")({
		Name = props.Name or "Label",
		Size = resolveProp(props.Size) or UDim2.fromOffset(0, 0),
		Position = resolveProp(props.Position),
		AnchorPoint = resolveProp(props.AnchorPoint),
		LayoutOrder = resolveProp(props.LayoutOrder),
		Visible = resolveProp(props.Visible),
		ZIndex = resolveProp(props.ZIndex),
		AutomaticSize = resolveProp(props.AutomaticSize) or Enum.AutomaticSize.XY,
		Text = resolveProp(props.Text),
		TextSize = textSize or Constants.TextSize,
		FontFace = function()
			local family = Font.fromEnum(fluid.read(font) or Constants.Font)
			local size = fluid.read(textSize) or Constants.TextSize
			local weight = fluid.read(fontWeight) or weightForSize(size)

			return Font.new(family.Family, weight, family.Style)
		end,
		RichText = resolveProp(props.RichText),
		TextWrapped = resolveProp(props.TextWrapped),
		TextXAlignment = resolveProp(props.TextXAlignment),
		TextYAlignment = resolveProp(props.TextYAlignment),
		TextTruncate = resolveProp(props.TextTruncate),
		TextTransparency = resolveProp(props.TextTransparency),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		TextColor3 = function()
			return resolveColorPreset(palette(), fluid.read(textColor))
		end,
		table.unpack(props),
	})
end

return Label
