--[=[
	@class SequenceField

	Field that sums up a `ColorSequence` or a `NumberSequence` and opens its
	editor in a popup. `PropertyGrid` uses it for the properties of that kind.

	```luau
	SequenceField({
		Value = gradient,
		Changed = gradient,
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
const resolveProp = require("@utils/resolveProp")

const ColorSequencePicker = require("@components/ColorSequencePicker")
const FieldButton = require("@components/FieldButton")
const NumberSequencePicker = require("@components/NumberSequencePicker")
const Popover = require("@components/Popover")

const create = fluid.create

const SWATCH_SIZE = Vector2.new(40, 12)
const POPUP_WIDTH = 260
const POPUP_PADDING = 10

--[=[
	@interface Props
	@within SequenceField
	.Value CommonProps.UsedAs<ColorSequence | NumberSequence>
	.Mixed CommonProps.UsedAs<boolean>?
	.Min number?
	.Max number?
	.Bare boolean?
	.Disabled CommonProps.UsedAs<boolean>?
	.Changed ((sequence: any) -> ())?
	.OpenRef ((open: () -> ()) -> ())?
	.Theme Theme.Palette?

	The kind of sequence is read when the field is built and must not change
	afterwards. `Min` and `Max` are the bounds of the graph of a `NumberSequence`;
	without `Max` it is the highest value when the popup first opens, and 1 at
	least. `Mixed` shows a dash instead of the value.

	`OpenRef` receives the function that opens it.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<ColorSequence | NumberSequence>,
	Mixed: CommonProps.UsedAs<boolean>?,
	Min: number?,
	Max: number?,
	Bare: boolean?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Changed: ((sequence: any) -> ())?,
	OpenRef: ((open: () -> ()) -> ())?,
	Theme: Theme.Palette?,
}

local function describe(sequence: NumberSequence): string
	local values = {}
	for _, keypoint in sequence.Keypoints do
		local text = tostring(math.round(keypoint.Value * 100) / 100)
		if values[#values] ~= text then
			table.insert(values, text)
		end
	end

	return table.concat(values, ", ")
end

local function getHighest(sequence: NumberSequence): number
	local highest = 1
	for _, keypoint in sequence.Keypoints do
		highest = math.max(highest, math.ceil(keypoint.Value))
	end

	return highest
end

--[=[
	@within SequenceField

	@param props SequenceField.Props
	@return TextButton
]=]
local function SequenceField(props: Props)
	local palette = usePalette(props.Theme)

	local value = resolveProp(props.Value) :: any
	local mixed = resolveProp(props.Mixed)
	local open = fluid.source(false)

	local function getValue(): any
		return fluid.read(value)
	end

	local function isMixed(): boolean
		return fluid.read(mixed) == true
	end

	local isColor = typeof(fluid.untrack(getValue)) == "ColorSequence"

	local function Swatch()
		return create("Frame")({
			Name = "Swatch",
			LayoutOrder = 1,
			Size = UDim2.fromOffset(SWATCH_SIZE.X, SWATCH_SIZE.Y),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			Visible = function()
				return not isMixed()
			end,
			corner(),
			create("UIStroke")({
				Color = function()
					return palette().Border
				end,
			}),
			create("UIGradient")({ Color = getValue }),
		})
	end

	if props.OpenRef then
		props.OpenRef(function()
			open(true)
		end)
	end

	return FieldButton(
		{
			Name = props.Name or "SequenceField",
			Size = props.Size,
			Position = props.Position,
			AnchorPoint = props.AnchorPoint,
			LayoutOrder = props.LayoutOrder,
			Visible = props.Visible,
			ZIndex = props.ZIndex,
			Open = open,
			Text = function()
				if isMixed() then
					return ""
				end

				return if isColor then `{#getValue().Keypoints} colors` else describe(getValue())
			end,
			Placeholder = Constants.MixedText,
			Bare = props.Bare,
			Disabled = props.Disabled,
			Leading = if isColor then Swatch() else nil,
			Theme = props.Theme,
			Activated = function()
				open(not open())
			end,
			Popover({
				Name = "SequencePopup",
				Open = open,
				Padding = POPUP_PADDING,
				Width = POPUP_WIDTH,
				Align = "End",
				Theme = props.Theme,
				Dismissed = function()
					open(false)
				end,
				Render = function()
					local editorProps: any = {
						Value = value,
						Changed = props.Changed,
						Theme = props.Theme,
					}

					if isColor then
						return ColorSequencePicker(editorProps)
					end

					editorProps.Min = props.Min
					editorProps.Max = props.Max
						or fluid.untrack(function()
							return getHighest(getValue())
						end)

					return NumberSequencePicker(editorProps)
				end,
			}),
			childrenOf(props),
		} :: any
	)
end

return SequenceField
