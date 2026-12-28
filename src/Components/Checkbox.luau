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
const DRAW: Motion.Transition = { tween = { duration = 0.2, easing = "quadOut" } }
const ERASE: Motion.Transition = { tween = { duration = 0.12, easing = "quadOut" } }
const EDGE = 0.1
const WIPE = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0),
	NumberSequenceKeypoint.new(0.5 - EDGE, 0),
	NumberSequenceKeypoint.new(0.5 + EDGE, 1),
	NumberSequenceKeypoint.new(1, 1),
})

local function useDrawn(shown: () -> boolean): () -> number
	return useAnimation(
		function()
			return if shown() then 1 else 0
		end,
		function()
			return if shown() then DRAW else ERASE
		end
	)
end

local function Wipe(drawn: () -> number)
	return create("UIGradient")({
		Transparency = WIPE,
		Offset = function()
			local reach = 0.5 + EDGE
			return Vector2.new(-reach + reach * 2 * drawn(), 0)
		end,
	})
end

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

	local fill = useAnimation(function()
		if not isChecked() and not isMixed() then
			return palette().Background
		end

		return if pressed() then palette().AccentPressed
			elseif hovering() and not isDisabled() then palette().AccentHover
			else palette().Accent
	end)

	local check = useDrawn(isChecked)
	local dash = useDrawn(isMixed)

	local transparency = useAnimation(function()
		return if isDisabled() then DISABLED_TRANSPARENCY else 0
	end)

	fluid.effect(function()
		setCursor(if not hovering() then nil elseif isDisabled() then Cursor.Forbidden else Cursor.PointingHand)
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
				BackgroundColor3 = fill,
				BackgroundTransparency = transparency,
				BorderSizePixel = 0,
				corner(),
				create("UIStroke")({
					Color = border,
					Transparency = transparency,
				}),
				create("ImageLabel")({
					Name = "Check",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromOffset(CHECK_SIZE, CHECK_SIZE),
					BackgroundTransparency = 1,
					Image = Icons.Check,
					ImageColor3 = Color3.new(1, 1, 1),
					Visible = function()
						return check() > 0
					end,
					Wipe(check),
				}),
				create("Frame")({
					Name = "Dash",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromOffset(DASH_SIZE.X, DASH_SIZE.Y),
					BackgroundColor3 = Color3.new(1, 1, 1),
					BorderSizePixel = 0,
					Visible = function()
						return dash() > 0
					end,
					Wipe(dash),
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
