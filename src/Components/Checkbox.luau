--[=[
	@class Checkbox

	Square check with an optional label. Controlled, like `Switch`: `Activated` is
	called with the value a click asks for.

	```luau
	Checkbox({
		Text = "Modules autocomplete",
		Value = enabled,
		Activated = enabled,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Cursor = require("@config/Cursor")
const Icons = require("@config/Icons")
const Motion = require("@config/Motion")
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
const resolveProp = require("@utils/resolveProp")

const Label = require("@components/Label")

const create = fluid.create

const BOX_SIZE = 16
const CHECK_SIZE = 14
const DASH_SIZE = Vector2.new(8, 2)
const DISABLED_TRANSPARENCY = 0.5

--[=[
	@interface Props
	@within Checkbox
	.Value CommonProps.UsedAs<boolean | "Mixed">?
	.Text CommonProps.UsedAs<string>?
	.Disabled CommonProps.UsedAs<boolean>?
	.Activated ((next: boolean) -> ())?
	.Theme Theme.Palette?

	A "Mixed" value shows a dash, for a parent whose children disagree. Clicking
	it asks for `true`. The label is part of the hit target.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<(boolean | "Mixed")?>?,
	Text: CommonProps.UsedAs<string>?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Activated: ((next: boolean) -> ())?,
	Theme: Theme.Palette?,
}

--[=[
	@within Checkbox

	@param props Checkbox.Props
	@return TextButton
]=]
local function Checkbox(props: Props)
	local palette = usePalette(props.Theme)

	local value = resolveProp(props.Value) :: any
	local text = resolveProp(props.Text)
	local disabled = resolveProp(props.Disabled)

	local hovering, bindHover = useHover()
	local pressed, bindPress = usePress()
	local setCursor = useCursor()

	local function isDisabled(): boolean
		return fluid.read(disabled) == true
	end

	local function isMixed(): boolean
		return fluid.read(value) == "Mixed"
	end

	local function isChecked(): boolean
		return fluid.read(value) == true
	end

	local border = useAnimation(function()
		if isChecked() or isMixed() then
			return if hovering() and not isDisabled() then palette().AccentHover else palette().Accent
		end

		return palette().Border
	end)

	local fill = useAnimation(
		function()
			return if isChecked() or isMixed() then 1 else 0
		end,
		Motion.Snappy
	)

	local check = useAnimation(
		function()
			return if isChecked() then 1 else 0
		end,
		Motion.Smooth
	)

	local dash = useAnimation(
		function()
			return if isMixed() then 1 else 0
		end,
		Motion.Smooth
	)

	local transparency = useAnimation(function()
		return if isDisabled() then DISABLED_TRANSPARENCY else 0
	end)

	fluid.effect(function()
		setCursor(if hovering() and not isDisabled() then Cursor.PointingHand else nil)
	end)

	local function activate()
		if props.Activated and not isDisabled() then
			props.Activated(not isChecked())
		end
	end

	return create("TextButton")({
		layoutProps(props, "Checkbox"),
		AutomaticSize = if props.Size then Enum.AutomaticSize.None else Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Active = function()
			return not isDisabled()
		end,
		Activated = activate,
		bindHover,
		bindPress,
		useTabStop({
			Activated = activate,
			IsEnabled = function()
				return props.Activated ~= nil and not isDisabled()
			end,
		}),
		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			Padding = UDim.new(0, 8),
		}),
		create("Frame")({
			Name = "Slot",
			LayoutOrder = 1,
			Size = UDim2.fromOffset(BOX_SIZE, BOX_SIZE),
			BackgroundTransparency = 1,
			create("Frame")({
				Name = "Box",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.new(1, -2, 1, -2),
				BackgroundColor3 = function()
					return palette().Background
				end,
				BackgroundTransparency = transparency,
				BorderSizePixel = 0,
				corner(),
				create("UIStroke")({
					Color = border,
					Transparency = transparency,
				}),
				create("Frame")({
					Name = "Fill",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromScale(1, 1),
					BackgroundColor3 = function()
						return if pressed() then palette().AccentPressed
							elseif hovering() then palette().AccentHover
							else palette().Accent
					end,
					BackgroundTransparency = function()
						return 1 - fill() * (1 - transparency())
					end,
					BorderSizePixel = 0,
					corner(),
				}),
				create("ImageLabel")({
					Name = "Check",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromOffset(CHECK_SIZE, CHECK_SIZE),
					BackgroundTransparency = 1,
					Image = Icons.Check,
					ImageColor3 = Color3.new(1, 1, 1),
					ImageTransparency = function()
						return 1 - check()
					end,
					Visible = function()
						return check() > 0.05
					end,
				}),
				create("Frame")({
					Name = "Dash",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromOffset(DASH_SIZE.X, DASH_SIZE.Y),
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = function()
						return 1 - dash()
					end,
					BorderSizePixel = 0,
					Visible = function()
						return dash() > 0.05
					end,
				}),
			}),
		}),
		Label({
			Name = "Text",
			LayoutOrder = 2,
			Text = text,
			TextColor = function()
				return if isDisabled() then "Muted" else "Title"
			end,
			Theme = props.Theme,
			Visible = function()
				return (fluid.read(text) or "") ~= ""
			end,
		}),
		childrenOf(props),
	})
end

return Checkbox
