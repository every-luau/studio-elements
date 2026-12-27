--[=[
	@class Slider

	Picks a number by dragging a knob. The knob carries its value in a bubble while
	it is dragged.

	```luau
	Slider({
		Value = volume,
		Min = 0,
		Max = 100,
		Step = 5,
		Changed = volume,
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
const useDrag = require("@hooks/useDrag")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const layoutProps = require("@utils/layoutProps")
const resolveProp = require("@utils/resolveProp")

const Label = require("@components/Label")
const Popover = require("@components/Popover")

const create = fluid.create

const TRACK_THICKNESS = 4
const KNOB_SIZE = 12
const HEIGHT = 16
const VALUE_WIDTH = 36
const DISABLED_TRANSPARENCY = 0.5

--[=[
	@interface Props
	@within Slider
	.Value CommonProps.UsedAs<number>
	.Min number?
	.Max number?
	.Step number?
	.ShowValue boolean?
	.Bubble boolean?
	.Format ((value: number) -> string)?
	.Disabled CommonProps.UsedAs<boolean>?
	.Changed ((value: number) -> ())?
	.Committed ((value: number) -> ())?
	.Theme Theme.Palette?

	Goes from `Min` to `Max` (defaults to 0 and 1), snapped to `Step` when there
	is one. `Changed` is called all along the drag and `Committed` once at the
	end of it, which is where to record an undo step. `ShowValue` writes the value
	on the right; `Bubble` (defaults to `true`) shows it above the knob.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<number>,
	Min: number?,
	Max: number?,
	Step: number?,
	ShowValue: boolean?,
	Bubble: boolean?,
	Format: ((value: number) -> string)?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Changed: ((value: number) -> ())?,
	Committed: ((value: number) -> ())?,
	Theme: Theme.Palette?,
}

local function round(): UICorner
	return create("UICorner")({ CornerRadius = UDim.new(0.5, 0) })
end

local function defaultFormat(value: number): string
	return tostring(math.round(value * 100) / 100)
end

--[=[
	@within Slider

	@param props Slider.Props
	@return Frame
]=]
local function Slider(props: Props)
	local palette = usePalette(props.Theme)

	local value = resolveProp(props.Value)
	local disabled = resolveProp(props.Disabled)
	local min = props.Min or 0
	local max = props.Max or 1
	local format = props.Format or defaultFormat

	local hovering, bindHover = useHover()
	local setCursor = useCursor()
	local rail: Frame? = nil

	local function isDisabled(): boolean
		return fluid.read(disabled) == true
	end

	local function getValue(): number
		return math.clamp(fluid.read(value) or min, min, max)
	end

	local function setFromPosition(position: Vector2)
		if not rail or not props.Changed then
			return
		end

		local alpha = math.clamp((position.X - rail.AbsolutePosition.X) / math.max(rail.AbsoluteSize.X, 1), 0, 1)
		local nextValue = min + alpha * (max - min)

		if props.Step then
			nextValue = min + math.round((nextValue - min) / props.Step) * props.Step
		end

		nextValue = math.clamp(nextValue, min, max)

		if nextValue ~= fluid.read(value) then
			props.Changed(nextValue)
		end
	end

	local dragging, bindDrag = useDrag({
		Enabled = function()
			return not isDisabled()
		end,
		Moved = setFromPosition,
		Ended = function()
			if props.Committed then
				props.Committed(getValue())
			end
		end,
	})

	local function isActive(): boolean
		return (hovering() or dragging()) and not isDisabled()
	end

	local alpha = useAnimation(
		function()
			return if max == min then 0 else (getValue() - min) / (max - min)
		end,
		function()
			return if dragging() then Motion.Follow else Motion.Snappy
		end
	)

	local accent = useAnimation(function()
		return if isDisabled() then palette().TextMuted
			elseif isActive() then palette().AccentHover
			else palette().Accent
	end)

	local transparency = useAnimation(function()
		return if isDisabled() then DISABLED_TRANSPARENCY else 0
	end)

	fluid.effect(function()
		setCursor(if dragging() then Cursor.ClosedHand elseif isActive() then Cursor.OpenHand else nil, dragging())
	end)

	local reserved = if props.ShowValue then VALUE_WIDTH else 0
	return create("Frame")({
		layoutProps(props, "Slider", UDim2.new(1, 0, 0, HEIGHT)),
		BackgroundTransparency = 1,
		create("Frame")({
			Name = "HitArea",
			Active = true,
			Size = UDim2.new(1, -reserved, 1, 0),
			BackgroundTransparency = 1,
			bindHover,
			bindDrag,
			create("Frame")({
				Name = "Rail",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.new(1, -KNOB_SIZE, 0, TRACK_THICKNESS),
				BackgroundColor3 = function()
					return palette().TrackOff
				end,
				BorderSizePixel = 0,
				fluid.action(function(instance: Instance)
					rail = instance :: Frame
				end),
				round(),
				create("Frame")({
					Name = "Fill",
					Size = function()
						return UDim2.fromScale(math.clamp(alpha(), 0, 1), 1)
					end,
					BackgroundColor3 = accent,
					BackgroundTransparency = transparency,
					BorderSizePixel = 0,
					round(),
				}),
				create("Frame")({
					Name = "Knob",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = function()
						return UDim2.fromScale(math.clamp(alpha(), 0, 1), 0.5)
					end,
					Size = UDim2.fromOffset(KNOB_SIZE, KNOB_SIZE),
					BackgroundColor3 = function()
						return if isDisabled() then palette().TextMuted else Color3.new(1, 1, 1)
					end,
					BorderSizePixel = 0,
					round(),
					create("UIStroke")({
						Color = accent,
						Thickness = 2,
					}),
					if props.Bubble ~= false then Popover({
							Name = "SliderBubble",
							Open = dragging,
							Side = "Top",
							Align = "Center",
							Gap = 6,
							Passive = true,
							Theme = props.Theme,
							Render = function()
								return create("Frame")({
									BackgroundTransparency = 1,
									AutomaticSize = Enum.AutomaticSize.XY,
									create("UIPadding")({
										PaddingLeft = UDim.new(0, 6),
										PaddingRight = UDim.new(0, 6),
										PaddingTop = UDim.new(0, 2),
										PaddingBottom = UDim.new(0, 2),
									}),
									Label({
										Text = function()
											return format(getValue())
										end,
										Theme = props.Theme,
									}),
								})
							end,
						})
						else nil,
				}),
			}),
		}),
		if props.ShowValue then Label({
				Name = "Value",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(1, 0),
				Size = UDim2.new(0, VALUE_WIDTH - Constants.Spacing, 1, 0),
				AutomaticSize = Enum.AutomaticSize.None,
				TextXAlignment = Enum.TextXAlignment.Right,
				Text = function()
					return format(getValue())
				end,
				TextColor = function()
					return if isActive() then "Title" else "Muted"
				end,
				Theme = props.Theme,
			})
			else nil,
		childrenOf(props),
	})
end

return Slider
