--[=[
	@class IconButton

	Square button that shows only an icon, for a toolbar or the end of a row.
	Leave the background to `Selected`: on its own it is just the icon.

	```lua
	IconButton({
		Icon = "trash-can",
		Tooltip = "Clear the output",
		Activated = clear,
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
const usePress = require("@hooks/usePress")
const useTabStop = require("@hooks/useTabStop")
const childrenOf = require("@utils/childrenOf")
const corner = require("@utils/corner")
const layoutProps = require("@utils/layoutProps")
const resolveIcon = require("@utils/resolveIcon")
const resolveProp = require("@utils/resolveProp")

const Icon = require("@components/Icon")
const Tooltip = require("@components/Tooltip")

const create = fluid.create

const ICON_SIZE = 16
const DISABLED_TRANSPARENCY = 0.5

--[=[
	@interface Props
	@within IconButton
	.Icon CommonProps.UsedAs<resolveIcon.IconLike>
	.IconSize number?
	.IconColor CommonProps.UsedAs<Color3>?
	.Tooltip CommonProps.UsedAs<string>?
	.Selected CommonProps.UsedAs<boolean>?
	.Disabled CommonProps.UsedAs<boolean>?
	.Activated (() -> ())?
	.Theme Theme.Palette?

	Extends `CommonProps.CommonProps`. `Selected` keeps the button filled and
	outlined, for a filter that is on. `IconColor` replaces the theme color.
]=]
export type Props = CommonProps.CommonProps & {
	Icon: CommonProps.UsedAs<resolveIcon.IconLike>,
	IconSize: number?,
	IconColor: CommonProps.UsedAs<Color3>?,
	Tooltip: CommonProps.UsedAs<string>?,
	Selected: CommonProps.UsedAs<boolean>?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Activated: (() -> ())?,
	Theme: Theme.Palette?,
}

--[=[
	@within IconButton

	@param props IconButton.Props
	@return TextButton
]=]
local function IconButton(props: Props)
	local palette = usePalette(props.Theme)

	local iconColor = resolveProp(props.IconColor)
	local selected = resolveProp(props.Selected)
	local disabled = resolveProp(props.Disabled)

	local hovering, bindHover = useHover()
	local pressed, bindPress = usePress()
	local setCursor = useCursor()

	local function isDisabled(): boolean
		return fluid.read(disabled) == true
	end

	local function isSelected(): boolean
		return fluid.read(selected) == true
	end

	local function isHovered(): boolean
		return hovering() and not isDisabled()
	end

	local fill = useAnimation(function()
		return if isHovered() and pressed() then palette().SurfacePressed else palette().SurfaceHover
	end)

	local fillTransparency = useAnimation(function()
		return if isHovered() or isSelected() then 0 else 1
	end)

	local color = useAnimation(function()
		local custom = fluid.read(iconColor)
		if custom then
			return custom
		end

		return if isHovered() or isSelected() then palette().Text else palette().TextMuted
	end)

	fluid.effect(function()
		setCursor(if not hovering() then nil elseif isDisabled() then Cursor.Forbidden else Cursor.PointingHand)
	end)

	local function activate()
		if props.Activated and not isDisabled() then
			props.Activated()
		end
	end

	return create("TextButton")({
		layoutProps(props, "IconButton", UDim2.fromOffset(Constants.ControlHeight, Constants.ControlHeight)),
		BackgroundColor3 = fill,
		BackgroundTransparency = fillTransparency,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		Activated = activate,
		bindHover,
		bindPress,
		useTabStop({
			Activated = activate,
			IsEnabled = function()
				return props.Activated ~= nil and not isDisabled()
			end,
		}),
		corner(),
		create("UIStroke")({
			Color = function()
				return palette().Border
			end,
			Transparency = function()
				return if isSelected() then 0 else 1
			end,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		Icon({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Icon = props.Icon,
			IconSize = props.IconSize or ICON_SIZE,
			Color = color,
			Transparency = function()
				return if isDisabled() then DISABLED_TRANSPARENCY else 0
			end,
			Theme = props.Theme,
		}),
		if props.Tooltip then Tooltip({ Text = props.Tooltip, Side = "Bottom", Theme = props.Theme }) else nil,
		childrenOf(props),
	})
end

return IconButton
