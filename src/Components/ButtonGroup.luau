--[=[
	@class ButtonGroup

	Buttons that touch each other, for a few actions that go together. They share the width,
	and each one goes down when it is pressed, like `Button`.

	```luau
	ButtonGroup({
		Variant = "Primary",
		Buttons = {
			{ Text = "Scale", Activated = toScale },
			{ Text = "Offset", Activated = toOffset },
		},
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Cursor = require("@config/Cursor")
const Motion = require("@config/Motion")
const Theme = require("@config/Theme")

const useAnimation = require("@hooks/useAnimation")
const useCursor = require("@hooks/useCursor")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")
const usePress = require("@hooks/usePress")
const useTabStop = require("@hooks/useTabStop")
const buttonTones = require("@utils/buttonTones")
const childrenOf = require("@utils/childrenOf")
const layoutProps = require("@utils/layoutProps")
const resolveIcon = require("@utils/resolveIcon")
const resolveProp = require("@utils/resolveProp")

const Icon = require("@components/Icon")
const Label = require("@components/Label")
const Tooltip = require("@components/Tooltip")

const create = fluid.create

const PRESS_OFFSET = 2
const ROUND = 3
const LINE = 1
const ICON_SIZE = 16
const DISABLED_TRANSPARENCY = 0.5
const RAISED = 2

--[=[
	@interface Item
	@within ButtonGroup
	.Text CommonProps.UsedAs<string>?
	.Icon CommonProps.UsedAs<resolveIcon.IconLike>?
	.Tooltip string?
	.Variant buttonTones.Variant?
	.Disabled CommonProps.UsedAs<boolean>?
	.Activated (() -> ())?
]=]
export type Item = {
	Text: CommonProps.UsedAs<string>?,
	Icon: CommonProps.UsedAs<resolveIcon.IconLike>?,
	Tooltip: string?,
	Variant: buttonTones.Variant?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Activated: (() -> ())?,
}

--[=[
	@interface Props
	@within ButtonGroup
	.Buttons { Item }
	.Variant buttonTones.Variant?
	.Disabled CommonProps.UsedAs<boolean>?
	.Theme Theme.Palette?

	Extends `CommonProps.CommonProps`. `Variant` and `Disabled` are for all of them, and an
	item can have its own. The group fills the width of its parent unless `Size` is set. Its
	height counts 2 pixels under the buttons, where they go when they are pressed.
]=]
export type Props = CommonProps.CommonProps & {
	Buttons: { Item },
	Variant: buttonTones.Variant?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Theme: Theme.Palette?,
}

--[=[
	@within ButtonGroup

	@param props ButtonGroup.Props
	@return Frame
]=]
local function ButtonGroup(props: Props)
	local palette = usePalette(props.Theme)
	local allDisabled = resolveProp(props.Disabled)
	local count = #props.Buttons

	local function Item(item: Item, index: number)
		local variant = item.Variant or props.Variant or "Default"
		local tones = buttonTones[variant]
		local text = resolveProp(item.Text)
		local icon = resolveProp(item.Icon) :: any
		local disabled = resolveProp(item.Disabled)

		local hovering, bindHover = useHover()
		local pressed, bindPress = usePress()
		local setCursor = useCursor()

		local function isDisabled(): boolean
			return fluid.read(disabled) == true or fluid.read(allDisabled) == true
		end

		local function getColor(field: string): Color3
			return (palette() :: any)[field]
		end

		local function getTextColor(): Color3
			return if isDisabled() then palette().TextMuted
				elseif variant == "Primary" then Color3.new(1, 1, 1)
				elseif variant == "Danger" then palette().Error
				else palette().Text
		end

		local function isDown(): boolean
			return pressed() and not isDisabled()
		end

		local fill = useAnimation(
			function()
				return getColor(
					if isDisabled() then tones.Fill
						elseif pressed() then tones.Pressed
						elseif hovering() then tones.Hover
						else tones.Fill
				)
			end,
			Motion.Smooth
		)

		local offset = useAnimation(
			function()
				return if isDown() then PRESS_OFFSET else 0
			end,
			Motion.Smooth
		)

		local function getTransparency(): number
			return if isDisabled() then DISABLED_TRANSPARENCY else 0
		end

		local function activate()
			if item.Activated and not isDisabled() then
				item.Activated()
			end
		end

		fluid.effect(function()
			setCursor(if not hovering() then nil elseif isDisabled() then Cursor.Forbidden else Cursor.PointingHand)
		end)

		local left = UDim.new(0, if index == 1 then ROUND else 0)
		local right = UDim.new(0, if index == count then ROUND else 0)

		return create("TextButton")({
			Name = `Button{index}`,
			Position = function()
				return UDim2.new((index - 1) / count, (index - 1) * LINE / count, 0, math.round(offset()))
			end,
			Size = UDim2.new(1 / count, -(count - 1) * LINE / count, 1, -PRESS_OFFSET),
			BackgroundColor3 = fill,
			BackgroundTransparency = getTransparency,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			ZIndex = function()
				return if hovering() then RAISED else 1
			end,
			Active = function()
				return not isDisabled()
			end,
			Activated = activate,
			bindHover,
			bindPress,
			useTabStop({
				Activated = activate,
				IsEnabled = function()
					return item.Activated ~= nil and not isDisabled()
				end,
			}),
			create("UICorner")({
				TopLeftRadius = left,
				BottomLeftRadius = left,
				TopRightRadius = right,
				BottomRightRadius = right,
			}),
			create("UIStroke")({
				Color = function()
					return getColor(tones.Border)
				end,
				Thickness = LINE,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Transparency = getTransparency,
			}),
			create("Frame")({
				Name = "Content",
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 6),
				}),
				if item.Icon then Icon(
						{
							LayoutOrder = 1,
							Icon = icon,
							IconSize = ICON_SIZE,
							Color = getTextColor,
							Theme = props.Theme,
						} :: any
					)
					else nil,
				if item.Text then Label(
						{
							LayoutOrder = 2,
							Text = text,
							TextColor = getTextColor,
							Theme = props.Theme,
						} :: any
					)
					else nil,
			}),
			if item.Tooltip then Tooltip({ Text = item.Tooltip, Theme = props.Theme } :: any) else nil,
		})
	end

	local buttons = {}
	for index, item in props.Buttons do
		buttons[index] = Item(item, index)
	end

	return create("Frame")({
		layoutProps(props, "ButtonGroup", UDim2.new(1, 0, 0, Constants.ControlHeight + PRESS_OFFSET)),
		BackgroundTransparency = 1,
		buttons,
		childrenOf(props),
	})
end

return ButtonGroup
