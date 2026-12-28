--[=[
	@class ToggleButton

	Button that stays down, for a tool or a filter that is on or off. Controlled,
	like `Switch`.

	```luau
	ToggleButton({
		Text = "Snap",
		Value = snapping,
		Activated = snapping,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Cursor = require("@config/Cursor")
const Theme = require("@config/Theme")

const useAnimation = require("@hooks/useAnimation")
const useCursor = require("@hooks/useCursor")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const corner = require("@utils/corner")
const layoutProps = require("@utils/layoutProps")
const resolveIcon = require("@utils/resolveIcon")
const resolveProp = require("@utils/resolveProp")

const Icon = require("@components/Icon")
const Label = require("@components/Label")

const create = fluid.create

const ICON_SIZE = 16
const DISABLED_TRANSPARENCY = 0.5

--[=[
	@interface Props
	@within ToggleButton
	.Value CommonProps.UsedAs<boolean>?
	.Text CommonProps.UsedAs<string>?
	.Icon CommonProps.UsedAs<resolveIcon.IconLike>?
	.Disabled CommonProps.UsedAs<boolean>?
	.Activated ((next: boolean) -> ())?
	.Theme Theme.Palette?
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<boolean>?,
	Text: CommonProps.UsedAs<string>?,
	Icon: CommonProps.UsedAs<resolveIcon.IconLike>?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Activated: ((next: boolean) -> ())?,
	Theme: Theme.Palette?,
}

--[=[
	@within ToggleButton

	@param props ToggleButton.Props
	@return TextButton
]=]
local function ToggleButton(props: Props)
	local palette = usePalette(props.Theme)

	local value = resolveProp(props.Value)
	local text = resolveProp(props.Text)
	local icon = resolveProp(props.Icon)
	local disabled = resolveProp(props.Disabled)

	local hovering, bindHover = useHover()
	local setCursor = useCursor()

	local function isDisabled(): boolean
		return fluid.read(disabled) == true
	end

	local function isOn(): boolean
		return fluid.read(value) == true
	end

	local function isHovered(): boolean
		return hovering() and not isDisabled()
	end

	local fill = useAnimation(function()
		return if isOn() then palette().SurfacePressed
			elseif isHovered() then palette().SurfaceHover
			else palette().Surface
	end)

	local border = useAnimation(function()
		return if isOn() then palette().Selected else palette().Border
	end)

	local contentColor = useAnimation(function()
		return if isDisabled() then palette().TextMuted else palette().Text
	end)

	local transparency = useAnimation(function()
		return if isDisabled() then DISABLED_TRANSPARENCY else 0
	end)

	fluid.effect(function()
		setCursor(if not hovering() then nil elseif isDisabled() then Cursor.Forbidden else Cursor.PointingHand)
	end)

	return create("TextButton")({
		layoutProps(props, "ToggleButton", UDim2.fromOffset(0, Constants.ControlHeight)),
		AutomaticSize = if props.Size then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
		BackgroundColor3 = fill,
		BackgroundTransparency = transparency,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		Active = function()
			return not isDisabled()
		end,
		Activated = function()
			if props.Activated and not isDisabled() then
				props.Activated(not isOn())
			end
		end,
		bindHover,
		corner(),
		create("UIStroke")({
			Color = border,
			Transparency = transparency,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		create("Frame")({
			Name = "Content",
			Size = UDim2.fromScale(if props.Size then 1 else 0, 1),
			AutomaticSize = if props.Size then Enum.AutomaticSize.None else Enum.AutomaticSize.X,
			BackgroundTransparency = 1,
			ZIndex = 2,
			create("UIPadding")({
				PaddingLeft = UDim.new(0, 8),
				PaddingRight = UDim.new(0, 8),
			}),
			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Horizontal,
				SortOrder = Enum.SortOrder.LayoutOrder,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, 6),
			}),
			Icon({
				LayoutOrder = 1,
				Icon = props.Icon,
				IconSize = ICON_SIZE,
				Color = contentColor,
				Visible = function()
					return (fluid.read(icon) or "") ~= ""
				end,
				Theme = props.Theme,
			}),
			Label({
				Name = "Text",
				LayoutOrder = 2,
				Text = text,
				TextColor = contentColor,
				Theme = props.Theme,
				Visible = function()
					return (fluid.read(text) or "") ~= ""
				end,
			}),
		}),
		childrenOf(props),
	})
end

return ToggleButton
