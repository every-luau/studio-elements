--[=[
	@class Carousel

	Slides shown one at a time. Swipe them, use the arrows, or click a dot.

	```luau
	Carousel({
		Size = UDim2.new(1, 0, 0, 140),
		Slides = { WelcomeSlide, ShortcutsSlide, ThemesSlide },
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
const useDrag = require("@hooks/useDrag")
const useFrame = require("@hooks/useFrame")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const corner = require("@utils/corner")
const layoutProps = require("@utils/layoutProps")
const resolveProp = require("@utils/resolveProp")

const LazyPage = require("@components/LazyPage")

const create = fluid.create

const HEIGHT = 140
const FOOTER_HEIGHT = 20
const DOT_SIZE = 6
const DOT_STRETCH = 12
const DOT_GAP = 6
const ARROW_SIZE = 24
const SWIPE_SHARE = 0.18
const RUBBER = 0.25

--[=[
	@interface Props
	@within Carousel
	.Slides { () -> any }
	.Value CommonProps.UsedAs<number>?
	.Changed ((index: number) -> ())?
	.Loop boolean?
	.Autoplay number?
	.Arrows boolean?
	.Dots boolean?
	.Theme Theme.Palette?

	Keeps track of the slide by itself unless `Value` is given. `Autoplay` is the
	seconds spent on each slide; it waits while the pointer is over the carousel.
	`Loop` goes back to the first slide after the last. `Arrows` and `Dots` both
	default to `true`.
]=]
export type Props = CommonProps.CommonProps & {
	Slides: { () -> any },
	Value: CommonProps.UsedAs<number>?,
	Changed: ((index: number) -> ())?,
	Loop: boolean?,
	Autoplay: number?,
	Arrows: boolean?,
	Dots: boolean?,
	Theme: Theme.Palette?,
}

--[=[
	@within Carousel

	@param props Carousel.Props
	@return Frame
]=]
local function Carousel(props: Props)
	local palette = usePalette(props.Theme)

	local value = resolveProp(props.Value)
	local ownIndex = fluid.source(1)
	local pull = fluid.source(0)
	local width = fluid.source(1)
	local elapsed = 0

	local count = #props.Slides
	local hasDots = props.Dots ~= false and count > 1
	local hovering, bindHover = useHover()
	local setCursor = useCursor()

	local function getIndex(): number
		return math.clamp(fluid.read(value) or ownIndex(), 1, math.max(count, 1))
	end

	local function goTo(index: number)
		local target = if props.Loop then (index - 1) % count + 1 else math.clamp(index, 1, count)
		elapsed = 0

		if target == getIndex() then
			return
		end

		ownIndex(target)

		if props.Changed then
			props.Changed(target)
		end
	end

	local startX = 0

	local dragging, bindDrag = useDrag({
		Began = function(position)
			startX = position.X
		end,
		Moved = function(position)
			local distance = (position.X - startX) / math.max(width(), 1)
			local atEdge = (distance > 0 and getIndex() == 1) or (distance < 0 and getIndex() == count)
			pull(if atEdge then distance * RUBBER else distance)
		end,
		Ended = function()
			local distance = pull()
			pull(0)

			if math.abs(distance) > SWIPE_SHARE then
				goTo(getIndex() - math.sign(distance))
			end
		end,
	})

	local position = useAnimation(
		function()
			return getIndex() - pull()
		end,
		function()
			return if dragging() then Motion.Follow else Motion.Glide
		end
	)

	fluid.effect(function()
		setCursor(
			if dragging() then Cursor.ClosedHand elseif hovering() and count > 1 then Cursor.OpenHand else nil,
			dragging()
		)
	end)

	if props.Autoplay and count > 1 then
		local delay = props.Autoplay

		useFrame(
			function()
				return not hovering() and not dragging()
			end,
			function(deltaTime)
				elapsed += deltaTime

				if elapsed >= delay then
					goTo(getIndex() % count + 1)
					elapsed = 0
				end
			end
		)
	end

	local function Arrow(direction: number)
		local overArrow, bindArrowHover = useHover()

		local shown = useAnimation(
			function()
				local canMove = props.Loop or (getIndex() + direction >= 1 and getIndex() + direction <= count)
				return if hovering() and canMove and not dragging() then 1 else 0
			end,
			Motion.Snappy
		)

		local fill = useAnimation(function()
			return if overArrow() then palette().SurfaceHover else palette().Surface
		end)

		local side = if direction > 0 then 1 else 0
		return create("ImageButton")({
			Name = if direction > 0 then "Next" else "Previous",
			AnchorPoint = Vector2.new(side, 0.5),
			Position = UDim2.new(side, -direction * 8, 0.5, 0),
			Size = UDim2.fromOffset(ARROW_SIZE, ARROW_SIZE),
			BackgroundColor3 = fill,
			BackgroundTransparency = function()
				return 1 - shown()
			end,
			BorderSizePixel = 0,
			AutoButtonColor = false,
			Image = "",
			ZIndex = 3,
			Visible = function()
				return shown() > 0.02
			end,
			Activated = function()
				goTo(getIndex() + direction)
			end,
			bindArrowHover,
			corner(),
			create("UIStroke")({
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = function()
					return palette().Border
				end,
				Transparency = function()
					return 1 - shown()
				end,
			}),
			create("ImageLabel")({
				Name = "Icon",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(16, 16),
				Rotation = if direction > 0 then 0 else 180,
				BackgroundTransparency = 1,
				Image = Icons.ChevronRight,
				ImageColor3 = function()
					return palette().Text
				end,
				ImageTransparency = function()
					return 1 - shown()
				end,
			}),
		})
	end

	local function Dot(index: number)
		local overDot, bindDotHover = useHover()

		local function nearness(): number
			return math.clamp(1 - math.abs(position() - index), 0, 1)
		end

		return create("TextButton")({
			Name = `Dot{index}`,
			LayoutOrder = index,
			Size = function()
				return UDim2.fromOffset(DOT_SIZE + DOT_STRETCH * nearness(), DOT_SIZE)
			end,
			BackgroundColor3 = function()
				local rest = if overDot() then palette().ScrollbarThumbHover else palette().ScrollbarThumb
				return rest:Lerp(palette().Accent, nearness())
			end,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			Activated = function()
				goTo(index)
			end,
			bindDotHover,
			create("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
		})
	end

	local slides = {}
	local dots = {}

	for index, render in props.Slides do
		table.insert(
			slides,
			LazyPage({
				Name = `Slide{index}`,
				Render = render,
				Shown = function()
					return math.abs(position() - index) < 0.998
				end,
				Position = function()
					return UDim2.fromScale(index - position(), 0)
				end,
			})
		)

		table.insert(dots, Dot(index))
	end

	return create("Frame")({
		layoutProps(props, "Carousel", UDim2.new(1, 0, 0, HEIGHT)),
		BackgroundTransparency = 1,
		create("Frame")({
			Name = "Viewport",
			Active = true,
			Size = UDim2.new(1, 0, 1, if hasDots then -FOOTER_HEIGHT else 0),
			BackgroundColor3 = function()
				return palette().Surface
			end,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			bindHover,
			bindDrag,
			fluid.changed(
				"AbsoluteSize",
				function(size: Vector2)
					width(size.X)
				end
			),
			corner(),
			create("UIStroke")({
				Color = function()
					return palette().Border
				end,
			}),
			slides,
			if props.Arrows ~= false and count > 1 then { Arrow(-1), Arrow(1) } else nil,
		}),
		if hasDots then create("Frame")({
				Name = "Dots",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, FOOTER_HEIGHT - 6),
				BackgroundTransparency = 1,
				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Center,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, DOT_GAP),
				}),
				dots,
			})
			else nil,
		childrenOf(props),
	})
end

return Carousel
