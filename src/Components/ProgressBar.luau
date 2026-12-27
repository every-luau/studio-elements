--[=[
	@class ProgressBar

	How far along something is. The fill moves to its new value, or back and
	forth when there is no value to show.

	```luau
	ProgressBar({ Value = progress, Text = "Indexing modules", ShowPercent = true })
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Motion = require("@config/Motion")
const Theme = require("@config/Theme")

const useAnimation = require("@hooks/useAnimation")
const useFrame = require("@hooks/useFrame")
const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const layoutProps = require("@utils/layoutProps")
const resolveColorPreset = require("@utils/resolveColorPreset")
const resolveProp = require("@utils/resolveProp")

const Label = require("@components/Label")

const create = fluid.create

const THICKNESS = 6
const TEXT_HEIGHT = 20
const SWEEP_DURATION = 1.6
const INDETERMINATE_WIDTH = 0.35

--[=[
	@interface Props
	@within ProgressBar
	.Value CommonProps.UsedAs<number>?
	.Text CommonProps.UsedAs<string>?
	.ShowPercent boolean?
	.Thickness number?
	.Color CommonProps.UsedAs<Color3 | resolveColorPreset.ColorPreset>?
	.Theme Theme.Palette?

	`Value` goes from 0 to 1; without one the bar is indeterminate. The fill
	turns to `Success` when it is full, unless a `Color` was given.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<number?>?,
	Text: CommonProps.UsedAs<string>?,
	ShowPercent: boolean?,
	Thickness: number?,
	Color: CommonProps.UsedAs<Color3 | resolveColorPreset.ColorPreset>?,
	Theme: Theme.Palette?,
}

local function round(): UICorner
	return create("UICorner")({ CornerRadius = UDim.new(0.5, 0) })
end

--[=[
	@within ProgressBar

	@param props ProgressBar.Props
	@return Frame
]=]
local function ProgressBar(props: Props)
	local palette = usePalette(props.Theme)

	local value = resolveProp(props.Value) :: any
	local text = resolveProp(props.Text)
	local color = resolveProp(props.Color)
	local clock = fluid.source(0)

	local thickness = props.Thickness or THICKNESS
	local hasHeader = props.Text ~= nil or props.ShowPercent == true

	local function getValue(): number?
		local current = fluid.read(value)
		return if current then math.clamp(current, 0, 1) else nil
	end

	local progress = useAnimation(
		function()
			return getValue() or 0
		end,
		Motion.Glide
	)

	local fill = useAnimation(
		function()
			local custom = fluid.read(color)
			if custom then
				return resolveColorPreset(palette(), custom)
			end

			return palette().Accent
		end,
		Motion.Slow
	)

	useFrame(
		function()
			return getValue() == nil
		end,
		function(deltaTime)
			clock((clock() + deltaTime / SWEEP_DURATION) % 1)
		end
	)

	local function fillStart(): number
		if getValue() then
			return 0
		end

		local wave = (1 - math.cos(clock() * math.pi * 2)) / 2
		return wave * (1 - INDETERMINATE_WIDTH)
	end

	return create("Frame")({
		layoutProps(props, "ProgressBar", UDim2.new(1, 0, 0, thickness + (if hasHeader then TEXT_HEIGHT else 0))),
		BackgroundTransparency = 1,
		if hasHeader then create("Frame")({
				Name = "Header",
				Size = UDim2.new(1, 0, 0, TEXT_HEIGHT - 4),
				BackgroundTransparency = 1,
				Label({
					Name = "Text",
					Size = UDim2.new(1, -40, 1, 0),
					AutomaticSize = Enum.AutomaticSize.None,
					Text = text,
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextXAlignment = Enum.TextXAlignment.Left,
					Theme = props.Theme,
				}),
				Label({
					Name = "Percent",
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.fromScale(1, 0),
					Size = UDim2.new(0, 40, 1, 0),
					AutomaticSize = Enum.AutomaticSize.None,
					Text = function()
						return if getValue() then `{math.round(math.clamp(progress(), 0, 1) * 100)}%` else ""
					end,
					TextColor = "Muted",
					TextXAlignment = Enum.TextXAlignment.Right,
					Theme = props.Theme,
					Visible = props.ShowPercent == true,
				}),
			})
			else nil,
		create("CanvasGroup")({
			Name = "Track",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, thickness),
			BackgroundColor3 = function()
				return palette().TrackOff
			end,
			BorderSizePixel = 0,
			round(),
			create("Frame")({
				Name = "Fill",
				Position = function()
					return UDim2.fromScale(fillStart(), 0)
				end,
				Size = function()
					return UDim2.fromScale(if getValue() then math.clamp(progress(), 0, 1) else INDETERMINATE_WIDTH, 1)
				end,
				BackgroundColor3 = fill,
				BorderSizePixel = 0,
				round(),
			}),
		}),
		childrenOf(props),
	})
end

return ProgressBar
