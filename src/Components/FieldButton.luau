--[=[
	@class FieldButton

	The closed state of anything that opens a list or a panel: `Dropdown`,
	`Combobox`, `DatePicker`, `ColorPicker`. Looks like an `Input`, with a caret
	that points up while it is open.
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Cursor = require("@config/Cursor")
const Icons = require("@config/Icons")
const Motion = require("@config/Motion")
const Theme = require("@config/Theme")

const useAnimation = require("@hooks/useAnimation")
const useCursor = require("@hooks/useCursor")
const useFieldStyle = require("@hooks/useFieldStyle")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")
const useTabStop = require("@hooks/useTabStop")
const childrenOf = require("@utils/childrenOf")
const corner = require("@utils/corner")
const layoutProps = require("@utils/layoutProps")
const resolveProp = require("@utils/resolveProp")

const Label = require("@components/Label")

const create = fluid.create

const CARET_SIZE = 12
const PADDING = 8

--[=[
	@interface Props
	@within FieldButton
	.Open () -> boolean
	.Text () -> string
	.Placeholder CommonProps.UsedAs<string>?
	.Leading any
	.Trailing any
	.Caret boolean?
	.Mono boolean?
	.Bare boolean?
	.Disabled CommonProps.UsedAs<boolean>?
	.Activated () -> ()
	.Theme Theme.Palette?

	`Bare` drops the fill and the border, for a field sitting in the value cell of
	a `Property`. `Leading` and `Trailing` are instances placed on either side of
	the text. `Caret` (defaults to `true`) can be turned off for a field that opens
	nothing under it.
]=]
export type Props = CommonProps.CommonProps & {
	Open: () -> boolean,
	Text: () -> string,
	Placeholder: CommonProps.UsedAs<string>?,
	Leading: any,
	Trailing: any,
	Caret: boolean?,
	Mono: boolean?,
	Bare: boolean?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Activated: () -> (),
	Theme: Theme.Palette?,
}

--[=[
	@within FieldButton

	@param props FieldButton.Props
	@return TextButton
]=]
local function FieldButton(props: Props)
	local palette = usePalette(props.Theme)

	local disabled = resolveProp(props.Disabled)
	local placeholder = resolveProp(props.Placeholder)

	local hovering, bindHover = useHover()
	local setCursor = useCursor()

	local function isDisabled(): boolean
		return fluid.read(disabled) == true
	end

	local style = useFieldStyle(
		palette,
		{
			Hovering = hovering,
			Focused = props.Open,
			Disabled = isDisabled,
			Bare = function()
				return props.Bare == true
			end,
		}
	)

	local caretColor = useAnimation(function()
		return if props.Open() then palette().Selected
			elseif hovering() and not isDisabled() then palette().Text
			else palette().TextMuted
	end)

	local flip = useAnimation(
		function()
			return if props.Open() then 180 else 0
		end,
		Motion.Snappy
	)

	fluid.effect(function()
		setCursor(if not hovering() then nil elseif isDisabled() then Cursor.Forbidden else Cursor.PointingHand)
	end)

	local inset = if props.Bare then 0 else PADDING
	return create("TextButton")({
		layoutProps(props, "FieldButton", UDim2.new(1, 0, 0, Constants.ControlHeight)),
		BackgroundColor3 = style.Fill,
		BackgroundTransparency = style.FillTransparency,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		Active = function()
			return not isDisabled()
		end,
		Activated = function()
			if not isDisabled() then
				props.Activated()
			end
		end,
		bindHover,
		useTabStop({
			Activated = props.Activated,
			IsEnabled = function()
				return not isDisabled()
			end,
		}),
		corner(),
		create("UIStroke")({
			Color = style.Border,
			Transparency = style.BorderTransparency,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		create("Frame")({
			Name = "Row",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			create("UIPadding")({
				PaddingLeft = UDim.new(0, inset),
				PaddingRight = UDim.new(0, math.max(inset - 2, 0)),
			}),
			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Horizontal,
				SortOrder = Enum.SortOrder.LayoutOrder,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 6),
			}),
			props.Leading,
			create("Frame")({
				Name = "TextArea",
				LayoutOrder = 2,
				Size = UDim2.fromScale(0, 1),
				BackgroundTransparency = 1,
				ClipsDescendants = true,
				create("UIFlexItem")({ FlexMode = Enum.UIFlexMode.Fill }),
				Label({
					Name = "Text",
					Size = UDim2.fromScale(1, 1),
					AutomaticSize = Enum.AutomaticSize.None,
					Font = if props.Mono then Constants.MonoFont else nil,
					TextSize = if props.Mono then Constants.TextSize - 1 else nil,
					Text = function()
						local text = props.Text()
						return if text == "" then fluid.read(placeholder) or "" else text
					end,
					TextColor = function()
						if props.Text() == "" then
							return palette().TextMuted
						end

						return if isDisabled() then palette().TextMuted else palette().Text
					end,
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextXAlignment = Enum.TextXAlignment.Left,
					Theme = props.Theme,
				}),
			}),
			props.Trailing,
			if props.Caret ~= false then create("ImageLabel")({
					Name = "Caret",
					LayoutOrder = 4,
					Size = UDim2.fromOffset(CARET_SIZE, CARET_SIZE),
					BackgroundTransparency = 1,
					Image = Icons.CaretDown,
					ImageColor3 = caretColor,
					Rotation = flip,
				})
				else nil,
		}),
		childrenOf(props),
	})
end

return FieldButton
