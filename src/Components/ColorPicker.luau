--[=[
	@class ColorPicker

	Color field: a swatch and its hex code, which open a `ColorPanel`.

	```luau
	ColorPicker({
		Value = color,
		Changed = color,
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

const ColorPanel = require("@components/ColorPanel")
const FieldButton = require("@components/FieldButton")
const Popover = require("@components/Popover")

const create = fluid.create

const SWATCH_SIZE = 14
const POPUP_PADDING = 8
const POPUP_WIDTH = 236

--[=[
	@interface Props
	@within ColorPicker
	.Value CommonProps.UsedAs<Color3>
	.Mixed CommonProps.UsedAs<boolean>?
	.Bare boolean?
	.Disabled CommonProps.UsedAs<boolean>?
	.Changed ((color: Color3) -> ())?
	.OpenChanged ((open: boolean) -> ())?
	.OpenRef ((open: () -> ()) -> ())?
	.Theme Theme.Palette?

	`Changed` is called all along a drag. `OpenChanged` tells when the popup
	closes, which is where to record an undo step. `Mixed` shows a dash instead of
	the color, for a field that stands for several ones.

	`OpenRef` receives the function that opens it.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<Color3>,
	Mixed: CommonProps.UsedAs<boolean>?,
	Bare: boolean?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Changed: ((color: Color3) -> ())?,
	OpenChanged: ((open: boolean) -> ())?,
	OpenRef: ((open: () -> ()) -> ())?,
	Theme: Theme.Palette?,
}

--[=[
	@within ColorPicker

	@param props ColorPicker.Props
	@return TextButton
]=]
local function ColorPicker(props: Props)
	local palette = usePalette(props.Theme)
	local value = resolveProp(props.Value) :: any
	local mixed = resolveProp(props.Mixed)
	local open = fluid.source(false)

	local function isMixed(): boolean
		return fluid.read(mixed) == true
	end

	local function setOpen(nextOpen: boolean)
		open(nextOpen)

		if props.OpenChanged then
			props.OpenChanged(nextOpen)
		end
	end

	if props.OpenRef then
		props.OpenRef(function()
			setOpen(true)
		end)
	end

	return FieldButton(
		{
			Name = props.Name or "ColorPicker",
			Size = props.Size,
			Position = props.Position,
			AnchorPoint = props.AnchorPoint,
			LayoutOrder = props.LayoutOrder,
			Visible = props.Visible,
			ZIndex = props.ZIndex,
			Open = open,
			Mono = true,
			Text = function()
				return if isMixed() then "" else `#{string.upper(fluid.read(value):ToHex())}`
			end,
			Placeholder = Constants.MixedText,
			Bare = props.Bare,
			Disabled = props.Disabled,
			Theme = props.Theme,
			Leading = create("Frame")({
				Name = "Swatch",
				LayoutOrder = 1,
				Size = UDim2.fromOffset(SWATCH_SIZE, SWATCH_SIZE),
				BackgroundColor3 = value,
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
			}),
			Activated = function()
				setOpen(not open())
			end,
			Popover({
				Name = "ColorPickerPopup",
				Open = open,
				Padding = POPUP_PADDING,
				Width = "Anchor",
				MinWidth = POPUP_WIDTH,
				Theme = props.Theme,
				Dismissed = function()
					setOpen(false)
				end,
				Render = function()
					return ColorPanel(
						{
							Value = value,
							Changed = props.Changed,
							AutoFocus = open,
							Theme = props.Theme,
						} :: any
					)
				end,
			}),
			childrenOf(props),
		} :: any
	)
end

return ColorPicker
