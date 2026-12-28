--[=[
	@class RadioButton

	One choice out of several. Use
	`RadioGroup` for a whole list, or this one to lay the choices out yourself.

	```luau
	RadioButton({
		Text = "Relative paths",
		Value = function()
			return style() == "Relative"
		end,
		Activated = function()
			style("Relative")
		end,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Cursor = require("@config/Cursor")
const Motion = require("@config/Motion")
const Theme = require("@config/Theme")

const useAnimation = require("@hooks/useAnimation")
const useCursor = require("@hooks/useCursor")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const layoutProps = require("@utils/layoutProps")
const resolveProp = require("@utils/resolveProp")

const Label = require("@components/Label")

const create = fluid.create

const RING_SIZE = 16
const DOT_SIZE = 8
const DISABLED_TRANSPARENCY = 0.5

--[=[
	@interface Props
	@within RadioButton
	.Value CommonProps.UsedAs<boolean>?
	.Text CommonProps.UsedAs<string>?
	.Description CommonProps.UsedAs<string>?
	.Disabled CommonProps.UsedAs<boolean>?
	.Activated (() -> ())?
	.Theme Theme.Palette?

	`Activated` is only called when the button is not the current choice.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<boolean>?,
	Text: CommonProps.UsedAs<string>?,
	Description: CommonProps.UsedAs<string>?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Activated: (() -> ())?,
	Theme: Theme.Palette?,
}

local function round(): UICorner
	return create("UICorner")({ CornerRadius = UDim.new(0.5, 0) })
end

--[=[
	@within RadioButton

	@param props RadioButton.Props
	@return TextButton
]=]
local function RadioButton(props: Props)
	local palette = usePalette(props.Theme)

	local value = resolveProp(props.Value)
	local text = resolveProp(props.Text)
	local description = resolveProp(props.Description)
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
		if isOn() then
			return if isHovered() then palette().AccentHover else palette().Accent
		end

		return if isHovered() then palette().RowHover else palette().Background
	end)

	local border = useAnimation(function()
		if isOn() then
			return if isHovered() then palette().AccentHover else palette().Accent
		end

		return palette().Border
	end)

	local dot = useAnimation(
		function()
			return if isOn() then 1 else 0
		end,
		Motion.Smooth
	)

	local transparency = useAnimation(function()
		return if isDisabled() then DISABLED_TRANSPARENCY else 0
	end)

	fluid.effect(function()
		setCursor(if not hovering() then nil elseif isDisabled() then Cursor.Forbidden else Cursor.PointingHand)
	end)

	return create("TextButton")({
		layoutProps(props, "RadioButton"),
		AutomaticSize = if props.Size then Enum.AutomaticSize.None else Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Active = function()
			return not isDisabled()
		end,
		Activated = function()
			if props.Activated and not isDisabled() and not isOn() then
				props.Activated()
			end
		end,
		bindHover,
		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			VerticalAlignment = Enum.VerticalAlignment.Top,
			Padding = UDim.new(0, 8),
		}),
		create("Frame")({
			Name = "Slot",
			LayoutOrder = 1,
			Size = UDim2.fromOffset(RING_SIZE, RING_SIZE),
			BackgroundTransparency = 1,
			create("Frame")({
				Name = "Ring",
				Position = UDim2.fromOffset(1, 1),
				Size = UDim2.new(1, -2, 1, -2),
				BackgroundColor3 = fill,
				BackgroundTransparency = transparency,
				BorderSizePixel = 0,
				round(),
				create("UIStroke")({
					Color = border,
					Transparency = transparency,
				}),
				create("Frame")({
					Name = "Dot",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0.5, 0.5),
					Size = UDim2.fromOffset(DOT_SIZE, DOT_SIZE),
					BackgroundColor3 = Color3.new(1, 1, 1),
					BackgroundTransparency = function()
						return 1 - dot()
					end,
					BorderSizePixel = 0,
					round(),
				}),
			}),
		}),
		create("Frame")({
			Name = "TextStack",
			LayoutOrder = 2,
			AutomaticSize = Enum.AutomaticSize.XY,
			BackgroundTransparency = 1,
			create("UIListLayout")({
				SortOrder = Enum.SortOrder.LayoutOrder,
			}),
			Label({
				Name = "Text",
				LayoutOrder = 1,
				Text = text,
				TextColor = function()
					return if isDisabled() then "Muted" else "Title"
				end,
				Theme = props.Theme,
			}),
			Label({
				Name = "Description",
				LayoutOrder = 2,
				Text = description,
				TextColor = "Muted",
				TextXAlignment = Enum.TextXAlignment.Left,
				Theme = props.Theme,
				Visible = function()
					return (fluid.read(description) or "") ~= ""
				end,
			}),
		}),
		childrenOf(props),
	})
end

return RadioButton
