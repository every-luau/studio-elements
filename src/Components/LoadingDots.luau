--[=[
	@class LoadingDots

	Row of dots that rise one after the other, for a short wait of unknown length.

	```luau
	LoadingDots({ Color = "Accent" })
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

const create = fluid.create

const DOT_SIZE = 6
const DOT_COUNT = 3
const PERIOD = 1.1
const DELAY = 0.13
const JUMP = 0.9
const REST_TRANSPARENCY = 0.6

--[=[
	@interface Props
	@within LoadingDots
	.Active CommonProps.UsedAs<boolean>?
	.Count number?
	.DotSize number?
	.Color CommonProps.UsedAs<Color3 | resolveColorPreset.ColorPreset>?
	.Theme Theme.Palette?

	Turning `Active` off shrinks the dots away and stops the animation, while the
	component keeps its room in the layout.
]=]
export type Props = CommonProps.CommonProps & {
	Active: CommonProps.UsedAs<boolean>?,
	Count: number?,
	DotSize: number?,
	Color: CommonProps.UsedAs<Color3 | resolveColorPreset.ColorPreset>?,
	Theme: Theme.Palette?,
}

--[=[
	@within LoadingDots

	@param props LoadingDots.Props
	@return Frame
]=]
local function LoadingDots(props: Props)
	local palette = usePalette(props.Theme)

	local active = resolveProp(props.Active)
	local color = resolveProp(props.Color)
	local clock = fluid.source(0)

	local count = props.Count or DOT_COUNT
	local dotSize = props.DotSize or DOT_SIZE
	local pitch = dotSize * 1.8
	local width = pitch * (count - 1) + dotSize
	local height = dotSize * (2 + JUMP)

	local function isActive(): boolean
		return fluid.read(active) ~= false
	end

	local shown = useAnimation(
		function()
			return if isActive() then 1 else 0
		end,
		Motion.Snappy
	)

	useFrame(
		isActive,
		function(deltaTime)
			clock((clock() + deltaTime) % PERIOD)
		end
	)

	local function getHop(index: number): number
		local phase = ((clock() - index * DELAY) % PERIOD) / PERIOD
		return if phase < 0.5 then math.sin(phase * 2 * math.pi) else 0
	end

	local dots = {}
	for index = 0, count - 1 do
		table.insert(
			dots,
			create("Frame")({
				Name = `Dot{index + 1}`,
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = function()
					return UDim2.new(0, dotSize / 2 + pitch * index, 0.5, -getHop(index) * dotSize * JUMP)
				end,
				Size = function()
					return UDim2.fromOffset(dotSize * shown(), dotSize * shown())
				end,
				BackgroundColor3 = function()
					return resolveColorPreset(palette(), fluid.read(color) or "Accent")
				end,
				BackgroundTransparency = function()
					return REST_TRANSPARENCY * (1 - getHop(index))
				end,
				BorderSizePixel = 0,
				create("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
			})
		)
	end

	return create("Frame")({
		layoutProps(props, "LoadingDots", UDim2.fromOffset(width, height)),
		BackgroundTransparency = 1,
		dots,
		childrenOf(props),
	})
end

return LoadingDots
