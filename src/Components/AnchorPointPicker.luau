--[=[
	@class AnchorPointPicker

	Picks an `AnchorPoint` on a small picture of the object: click, or drag the
	mark, which moves by steps of 0.25. `AnchorPointField` puts it in a popup.

	```luau
	local anchor = fluid.source(Vector2.new(0.5, 0.5))

	AnchorPointPicker({
		Value = anchor,
		Changed = anchor,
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
const useDrag = require("@hooks/useDrag")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const corner = require("@utils/corner")
const layoutProps = require("@utils/layoutProps")
const resolveProp = require("@utils/resolveProp")

const create = fluid.create

const DEFAULT_SIZE = 120
const DEFAULT_STEP = 0.25
const MIN_STEP = 0.05
const PRECISION = 1000
const STEPS = { 0, 0.5, 1 }
const EDGE = 0.05
const DOT_SIZE = 5
const MARK_SIZE = 11
const MARK_DRAG_SIZE = 14
const LINE_TRANSPARENCY = 0.3
const GUIDE_TRANSPARENCY = 0.55
const DISABLED_TRANSPARENCY = 0.5

--[=[
	@interface Props
	@within AnchorPointPicker
	.Value CommonProps.UsedAs<Vector2>
	.Step number?
	.Mixed CommonProps.UsedAs<boolean>?
	.Disabled CommonProps.UsedAs<boolean>?
	.Changed ((anchor: Vector2) -> ())?
	.Theme Theme.Palette?

	`Step` (defaults to 0.25) is what the point moves by. `Mixed` hides the mark, when the objects being edited do not share one value.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<Vector2>,
	Step: number?,
	Mixed: CommonProps.UsedAs<boolean>?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Changed: ((anchor: Vector2) -> ())?,
	Theme: Theme.Palette?,
}

--[=[
	@within AnchorPointPicker

	@param props AnchorPointPicker.Props
	@return Frame
]=]
local function AnchorPointPicker(props: Props)
	local palette = usePalette(props.Theme)
	local value = resolveProp(props.Value) :: any
	local mixed = resolveProp(props.Mixed)
	local disabled = resolveProp(props.Disabled)

	local hovering, bindHover = useHover()
	local setCursor = useCursor()
	local pad: GuiObject? = nil

	local function isDisabled(): boolean
		return fluid.read(disabled) == true
	end

	local function isMixed(): boolean
		return fluid.read(mixed) == true
	end

	local mark = useAnimation(
		function()
			local anchor: Vector2 = fluid.read(value)
			return Vector2.new(math.clamp(anchor.X, 0, 1), math.clamp(anchor.Y, 0, 1))
		end,
		Motion.Snappy
	)

	local markColor = useAnimation(function()
		return if isDisabled() then palette().TextMuted else palette().Accent
	end)

	local function Guide(size: UDim2, position: () -> UDim2)
		return create("Frame")({
			Name = "Guide",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = position,
			Size = size,
			BackgroundColor3 = markColor,
			BackgroundTransparency = GUIDE_TRANSPARENCY,
			BorderSizePixel = 0,
			Visible = function()
				return not isMixed()
			end,
		})
	end

	local function getStep(): number
		return math.max(props.Step or DEFAULT_STEP, MIN_STEP)
	end

	local function snap(position: number): number
		local step = getStep()
		local snapped = math.clamp(math.round(position / step) * step, 0, 1)

		return math.round(snapped * PRECISION) / PRECISION
	end

	local function pick(position: Vector2)
		if not pad or not props.Changed then
			return
		end

		local relative = (position - pad.AbsolutePosition) / pad.AbsoluteSize
		local inner = 1 - EDGE * 2
		local anchor = Vector2.new(snap((relative.X - EDGE) / inner), snap((relative.Y - EDGE) / inner))

		if isMixed() or anchor ~= fluid.untrack(value :: any) then
			props.Changed(anchor)
		end
	end

	local dragging, bindDrag = useDrag({
		Moved = pick,
		Enabled = function()
			return not isDisabled()
		end,
	})

	local markSize = useAnimation(
		function()
			return if dragging() then MARK_DRAG_SIZE else MARK_SIZE
		end,
		Motion.Snappy
	)

	fluid.effect(function()
		local isActive = (hovering() or dragging()) and not isDisabled()
		setCursor(
			if not isActive then nil elseif dragging() then Cursor.ClosedHand else Cursor.PointingHand,
			dragging()
		)
	end)

	local lines = {}
	for index = 1, math.round(1 / getStep()) - 1 do
		local offset = index * getStep()
		for _, isVertical in { true, false } do
			table.insert(
				lines,
				create("Frame")({
					Name = "Step",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = if isVertical then UDim2.fromScale(offset, 0.5) else UDim2.fromScale(0.5, offset),
					Size = if isVertical then UDim2.new(0, 1, 1, 0) else UDim2.new(1, 0, 0, 1),
					BackgroundColor3 = function()
						return palette().SurfacePressed
					end,
					BackgroundTransparency = LINE_TRANSPARENCY,
					BorderSizePixel = 0,
				})
			)
		end
	end

	local points = {}
	for _, y in STEPS do
		for _, x in STEPS do
			table.insert(
				points,
				create("Frame")({
					Name = `Point {x} {y}`,
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(x, y),
					Size = UDim2.fromOffset(DOT_SIZE, DOT_SIZE),
					BackgroundColor3 = function()
						return palette().TextMuted
					end,
					BackgroundTransparency = function()
						return if isDisabled() then DISABLED_TRANSPARENCY else 0
					end,
					BorderSizePixel = 0,
					create("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
				})
			)
		end
	end

	return create("Frame")({
		layoutProps(props, "AnchorPointPicker", UDim2.fromOffset(DEFAULT_SIZE, DEFAULT_SIZE)),
		BackgroundTransparency = 1,
		Active = true,
		bindHover,
		bindDrag,
		fluid.action(function(instance: Instance)
			pad = instance :: GuiObject
		end),
		create("Frame")({
			Name = "Object",
			Position = UDim2.fromScale(EDGE, EDGE),
			Size = UDim2.fromScale(1 - EDGE * 2, 1 - EDGE * 2),
			BackgroundColor3 = function()
				return palette().SurfaceHover
			end,
			BorderSizePixel = 0,
			corner(),
			create("UIStroke")({
				Color = function()
					return palette().SurfacePressed
				end,
			}),
			lines,
			Guide(
				UDim2.new(1, 0, 0, 1),
				function()
					return UDim2.fromScale(0.5, mark().Y)
				end
			),
			Guide(
				UDim2.new(0, 1, 1, 0),
				function()
					return UDim2.fromScale(mark().X, 0.5)
				end
			),
			points,
		}),
		create("Frame")({
			Name = "Mark",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = function()
				return UDim2.fromScale(EDGE + mark().X * (1 - EDGE * 2), EDGE + mark().Y * (1 - EDGE * 2))
			end,
			Size = function()
				return UDim2.fromOffset(markSize(), markSize())
			end,
			BackgroundColor3 = markColor,
			BorderSizePixel = 0,
			ZIndex = 3,
			Visible = function()
				return not isMixed()
			end,
			create("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
			create("UIStroke")({
				Color = Color3.new(1, 1, 1),
				Thickness = 2,
			}),
		}),
		childrenOf(props),
	})
end

return AnchorPointPicker
