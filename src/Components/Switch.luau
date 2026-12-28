--[=[
	@class Switch

	Themed toggle - track + sliding thumb, the boolean editor of ScriptingPlus.
	Controlled, like a real checkbox input: `Value` is the current state, `Activated` is called with
	the flipped value on click rather than mutating anything itself, since this
	component has no state of its own to mutate.

	```luau
	const fluid = require("@pkg/fluid")
	const Switch = require("@components/Switch")

	local enabled = fluid.source(false)
	local switch = Switch({
		Value = enabled,
		Activated = function(next: boolean)
			enabled(next)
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
const usePress = require("@hooks/usePress")
const useTabStop = require("@hooks/useTabStop")
const childrenOf = require("@utils/childrenOf")
const corner = require("@utils/corner")
const layoutProps = require("@utils/layoutProps")
const resolveProp = require("@utils/resolveProp")

const create = fluid.create

const TRACK_SIZE = Vector2.new(28, 16)
const THUMB_INSET = 2
const THUMB_DIAMETER = TRACK_SIZE.Y - THUMB_INSET * 2
const DISABLED_TRANSPARENCY = 0.5

--[=[
	@interface Props
	@within Switch
	.Value CommonProps.UsedAs<boolean>?
	.Mixed CommonProps.UsedAs<boolean>?
	.Disabled CommonProps.UsedAs<boolean>?
	.Activated ((next: boolean) -> ())?
	.Theme Theme.Palette?

	Extends `CommonProps.CommonProps`. `Mixed` leaves the thumb halfway, for a
	switch that stands for several values; a click then asks for `true`.
	`Theme` forces a specific palette instead
	of reading the ambient Studio theme, same as `Background`/`Label`/`Button`.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<boolean>?,
	Mixed: CommonProps.UsedAs<boolean>?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Activated: ((next: boolean) -> ())?,
	Theme: Theme.Palette?,
}

--[=[
	@within Switch

	@param props Switch.Props
	@return TextButton
]=]
local function Switch(props: Props)
	local palette = usePalette(props.Theme)

	local value = resolveProp(props.Value)
	local mixed = resolveProp(props.Mixed)
	local disabled = resolveProp(props.Disabled)

	local hovering, bindHover = useHover()
	local pressed, bindPress = usePress()
	local setCursor = useCursor()

	local function isMixed(): boolean
		return fluid.read(mixed) == true
	end

	local function isOn(): boolean
		return fluid.read(value) == true and not isMixed()
	end

	local function isDisabled(): boolean
		return fluid.read(disabled) == true
	end

	local trackColor = useAnimation(
		function()
			local current = palette()
			local isHovering = hovering() and not isDisabled()
			local isPressed = pressed() and not isDisabled()

			if isOn() then
				return if isPressed then current.AccentPressed
					elseif isHovering then current.AccentHover
					else current.Accent
			end

			return if isPressed then current.TrackOffPressed
				elseif isHovering then current.TrackOffHover
				else current.TrackOff
		end,
		Motion.Smooth
	)

	local transparency = useAnimation(
		function()
			return if isDisabled() then DISABLED_TRANSPARENCY else 0
		end,
		Motion.Smooth
	)

	local alpha = useAnimation(
		function()
			return if isMixed() then 0.5 elseif isOn() then 1 else 0
		end,
		Motion.Snappy
	)

	fluid.effect(function()
		setCursor(if not hovering() then nil elseif isDisabled() then Cursor.Forbidden else Cursor.PointingHand)
	end)

	local function activate()
		if props.Activated and not isDisabled() then
			props.Activated(not isOn())
		end
	end

	return create("TextButton")({
		layoutProps(props, "Switch", UDim2.fromOffset(TRACK_SIZE.X, TRACK_SIZE.Y)),
		Text = "",
		AutoButtonColor = false,
		BorderSizePixel = 0,
		BackgroundColor3 = trackColor,
		BackgroundTransparency = transparency,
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
		corner(TRACK_SIZE.Y / 2),
		create("Frame")({
			Name = "Thumb",
			AnchorPoint = function()
				return Vector2.new(alpha(), 0.5)
			end,
			Position = function()
				local inset = THUMB_INSET * (1 - alpha() * 2)
				return UDim2.new(alpha(), inset, 0.5, 0)
			end,
			Size = UDim2.fromOffset(THUMB_DIAMETER, THUMB_DIAMETER),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = transparency,
			BorderSizePixel = 0,
			corner(THUMB_DIAMETER / 2),
		}),
		childrenOf(props),
	})
end

return Switch
