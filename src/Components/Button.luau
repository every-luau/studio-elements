--[=[
	@class Button

	Clickable themed button. Background/border transitions between
	Default/Hover/Pressed/Disabled use a fixed-duration Ripple tween (not a
	spring - a spring's velocity-based settling caused a visible snap right
	at the end of a press/release), and text/icon reuse `Label`'s color
	presets.

	```luau
	const Fluid = require("@pkg/fluid")
	const Button = require("@components/Button")

	local button = Button({
		Text = "Save",
		Activated = function()
			print("Saved!")
		end,
	})
	```
]=]

const fluid = require("@pkg/fluid")
const liquid = require("@pkg/liquid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Cursor = require("@config/Cursor")
const Theme = require("@config/Theme")

const useCursor = require("@hooks/useCursor")
const useHover = require("@hooks/useHover")
const usePress = require("@hooks/usePress")
const useTabStop = require("@hooks/useTabStop")
const useTheme = require("@hooks/useTheme")
const childrenOf = require("@utils/childrenOf")
const resolveColorPreset = require("@utils/resolveColorPreset")
const resolveIcon = require("@utils/resolveIcon")
const resolveProp = require("@utils/resolveProp")

const Icon = require("@components/Icon")
const Label = require("@components/Label")

const create = fluid.create

const PRESS_OFFSET = 2
const ARROW_ICON = "rbxasset://studio_svg_textures/Shared/Ribbon/Dark/Standard/ArrowRightOutline@2x.png"

const TWEEN = { duration = 0.2, easing = "quadOut" }

export type Variant = "Default" | "Primary" | "Danger"

type Tones = {
	Fill: string,
	Hover: string,
	Pressed: string,
	Border: string,
}

const VARIANTS: { [Variant]: Tones } = {
	Default = { Fill = "Surface", Hover = "SurfaceHover", Pressed = "SurfacePressed", Border = "Border" },
	Primary = { Fill = "Accent", Hover = "AccentHover", Pressed = "AccentPressed", Border = "AccentPressed" },
	Danger = { Fill = "Surface", Hover = "SurfaceHover", Pressed = "SurfacePressed", Border = "Border" },
}

--[=[
	@interface Props
	@within Button
	.Text CommonProps.UsedAs<string>?
	.Description CommonProps.UsedAs<string>?
	.RichText CommonProps.UsedAs<boolean>?
	.TextColor CommonProps.UsedAs<Color3 | resolveColorPreset.ColorPreset>?
	.Icon CommonProps.UsedAs<resolveIcon.IconLike>?
	.IconRectOffset CommonProps.UsedAs<Vector2>?
	.IconRectSize CommonProps.UsedAs<Vector2>?
	.Arrow CommonProps.UsedAs<boolean>?
	.Variant CommonProps.UsedAs<Variant>?
	.Disabled CommonProps.UsedAs<boolean>?
	.PressAnimation CommonProps.UsedAs<boolean>?
	.Activated (() -> ())?
	.Theme Theme.Palette?

	Extends `CommonProps.CommonProps`. `Description` renders as smaller,
	always-Muted text under `Text` - only shown once `Text` is also set.
	`Arrow` shows Studio's own ArrowRightOutline ribbon icon on the right,
	tinted the same as `Icon`/`Text`. `PressAnimation` (defaults to `true`)
	toggles both the small downward shift and the SurfacePressed background
	color while the button is held down - off means pressing gives no
	feedback beyond the click itself; hover feedback is unaffected either
	way. `Disabled`'s dimming (background/border transparency) also tweens
	rather than snapping. The returned instance is actually a wrapper Frame
	sized to track the real (interactive) button inside it, with
	`PRESS_OFFSET` of headroom permanently reserved below it - the inner
	button sits flush against the top at rest and tweens down into that
	reserved space when pressed, so it never visually extends past the
	wrapper's own bounds. That matters because Roblox measures
	`AutomaticSize` (as `CardFooter`/`Card` use) from descendants' actual
	rendered bounds, not from a child's declared `Size` - without the
	reserved headroom, the inner button overflowing the wrapper mid-tween
	visibly grows any `AutomaticSize` ancestor in sync with the press, even
	though the wrapper's own measured size never changes.
	`Variant` is "Default", "Primary" to confirm, or "Danger" for what cannot be
	undone. `Theme` forces a specific palette, same as `Background`/`Label`.
]=]
export type Props = CommonProps.CommonProps & {
	Text: CommonProps.UsedAs<string>?,
	Description: CommonProps.UsedAs<string>?,
	RichText: CommonProps.UsedAs<boolean>?,
	TextColor: CommonProps.UsedAs<Color3 | resolveColorPreset.ColorPreset>?,
	Icon: CommonProps.UsedAs<resolveIcon.IconLike>?,
	IconRectOffset: CommonProps.UsedAs<Vector2>?,
	IconRectSize: CommonProps.UsedAs<Vector2>?,
	Arrow: CommonProps.UsedAs<boolean>?,
	Variant: CommonProps.UsedAs<Variant>?,
	Disabled: CommonProps.UsedAs<boolean>?,
	PressAnimation: CommonProps.UsedAs<boolean>?,
	Activated: (() -> ())?,
	Theme: Theme.Palette?,
}

--[=[
	@within Button

	@param props Button.Props
	@return Frame
]=]
local function Button(props: Props)
	local palette = if props.Theme then function()
			return props.Theme :: Theme.Palette
		end
		else useTheme()

	local disabled = resolveProp(props.Disabled)
	local pressAnimation = resolveProp(props.PressAnimation)
	local icon = resolveProp(props.Icon) :: any
	local rectOffset = resolveProp(props.IconRectOffset)
	local rectSize = resolveProp(props.IconRectSize)

	local function getIcon(): resolveIcon.IconLike?
		local current = fluid.read(icon)
		if type(current) ~= "string" or not (props.IconRectOffset or props.IconRectSize) then
			return current
		end

		return {
			Image = current,
			ImageRectOffset = fluid.read(rectOffset),
			ImageRectSize = fluid.read(rectSize),
			Tinted = true,
		}
	end

	local text = resolveProp(props.Text)
	local description = resolveProp(props.Description)
	local textColor = resolveProp(props.TextColor)
	local arrow = resolveProp(props.Arrow)
	local explicitSize = resolveProp(props.Size)
	local variant = resolveProp(props.Variant)

	local hovering, bindHover = useHover()
	local pressed, bindPress = usePress()
	local setCursor = useCursor()

	local function getTones(): Tones
		return VARIANTS[fluid.read(variant) or "Default"]
	end

	local function getColor(field: string): Color3
		return (palette() :: any)[field]
	end

	local backgroundColor, backgroundMotion = liquid.useMotion(getColor(getTones().Fill), { start = true })
	local borderColor, borderMotion = liquid.useMotion(getColor(getTones().Border), { start = true })
	local pressOffset, pressOffsetMotion = liquid.useMotion(0, { start = true })
	local disabledTransparency, disabledTransparencyMotion = liquid.useMotion(0, { start = true })
	local buttonSize = fluid.source(Vector2.new(0, 0))

	local function effectiveTextColor()
		if fluid.read(disabled) then
			return "Muted"
		end

		local color = fluid.read(textColor)
		if color ~= nil then
			return color
		end

		local current = fluid.read(variant)
		if current == "Primary" then
			return Color3.new(1, 1, 1)
		elseif current == "Danger" then
			return palette().Error
		end

		return color
	end

	local function hasDescription(): boolean
		local value = fluid.read(description)
		return value ~= nil and value ~= ""
	end

	fluid.effect(function()
		local tones = getTones()
		local isDisabled = fluid.read(disabled)
		local isPressed = pressed()
		local isHovering = hovering()

		local animatePress = fluid.read(pressAnimation)
		animatePress = animatePress == nil or animatePress

		backgroundMotion:tween(
			getColor(
				if isDisabled then tones.Fill
					elseif isPressed and animatePress then tones.Pressed
					elseif isHovering then tones.Hover
					else tones.Fill
			),
			TWEEN
		)

		borderMotion:tween(getColor(tones.Border), TWEEN)

		pressOffsetMotion:tween(if animatePress and isPressed and not isDisabled then PRESS_OFFSET else 0, TWEEN)

		disabledTransparencyMotion:tween(if isDisabled then 0.5 else 0, TWEEN)

		setCursor(if not isHovering then nil elseif isDisabled then Cursor.Forbidden else Cursor.PointingHand)
	end)

	local function activate()
		if props.Activated and not fluid.read(disabled) then
			props.Activated()
		end
	end

	return create("Frame")({
		Name = props.Name or "Button",
		Size = explicitSize
			or function()
				local size = buttonSize()
				return UDim2.fromOffset(size.X, size.Y + PRESS_OFFSET)
			end,
		Position = resolveProp(props.Position),
		AnchorPoint = resolveProp(props.AnchorPoint),
		LayoutOrder = resolveProp(props.LayoutOrder),
		Visible = resolveProp(props.Visible),
		ZIndex = resolveProp(props.ZIndex),
		BackgroundTransparency = 1,
		create("TextButton")({
			Name = "Interactive",
			AutomaticSize = Enum.AutomaticSize.XY,
			Size = UDim2.fromOffset(0, 0),
			Position = function()
				return UDim2.fromOffset(0, pressOffset())
			end,
			Text = "",
			AutoButtonColor = false,
			BorderSizePixel = 0,
			BackgroundColor3 = backgroundColor,
			BackgroundTransparency = disabledTransparency,
			Active = function()
				return not fluid.read(disabled)
			end,
			Activated = activate,
			bindHover,
			bindPress,
			useTabStop({
				Activated = activate,
				IsEnabled = function()
					return props.Activated ~= nil and not fluid.read(disabled)
				end,
			}),
			fluid.changed(
				"AbsoluteSize",
				function(size: Vector2)
					buttonSize(size)
				end
			),
			create("UIStroke")({
				Color = borderColor,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Transparency = disabledTransparency,
			}),
			create("UICorner")({
				CornerRadius = UDim.new(0, 3),
			}),
			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 8),
			}),
			create("UIPadding")({
				PaddingTop = UDim.new(0, 6),
				PaddingBottom = UDim.new(0, 6),
				PaddingLeft = UDim.new(0, 8),
				PaddingRight = UDim.new(0, 8),
			}),
			Icon({
				LayoutOrder = 1,
				Icon = getIcon,
				Visible = function()
					return (fluid.read(icon) or "") ~= ""
				end,
				Color = function()
					return resolveColorPreset(palette(), effectiveTextColor())
				end,
				Theme = props.Theme,
			}),
			create("Frame")({
				Name = "TextStack",
				LayoutOrder = 2,
				BackgroundTransparency = 1,
				Size = UDim2.fromOffset(0, 0),
				AutomaticSize = Enum.AutomaticSize.XY,
				Visible = function()
					local value = fluid.read(text)
					return value ~= nil and value ~= ""
				end,
				create("UIListLayout")({
					SortOrder = Enum.SortOrder.LayoutOrder,
					HorizontalAlignment = Enum.HorizontalAlignment.Left,
				}),
				Label({
					Name = "Title",
					LayoutOrder = 1,
					Text = text,
					RichText = props.RichText,
					TextColor = effectiveTextColor,
					Theme = props.Theme,
				}),
				Label({
					Name = "Description",
					LayoutOrder = 2,
					Text = description,
					TextSize = Constants.TextSize - 2,
					TextColor = "Muted",
					Theme = props.Theme,
					Visible = function()
						local value = fluid.read(description)
						return value ~= nil and value ~= ""
					end,
				}),
			}),
			create("Frame")({
				Name = "ArrowContainer",
				LayoutOrder = 3,
				BackgroundTransparency = 1,
				Size = function()
					return if hasDescription() then UDim2.fromOffset(16, 16) else UDim2.fromOffset(8, 16)
				end,
				Visible = function()
					return fluid.read(arrow) == true
				end,
				create("ImageLabel")({
					Name = "Arrow",
					BackgroundTransparency = 1,
					Position = function()
						return if hasDescription() then UDim2.fromOffset(0, 0) else UDim2.fromOffset(-4, 0)
					end,
					Size = UDim2.fromOffset(16, 16),
					Image = ARROW_ICON,
					ImageColor3 = function()
						return resolveColorPreset(palette(), effectiveTextColor())
					end,
				}),
			}),
		}),
		childrenOf(props),
	})
end

return Button
