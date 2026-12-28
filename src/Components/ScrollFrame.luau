--[=[
	@class ScrollFrame

	Scrolling container with a custom overlay scrollbar - Roblox's own
	`ScrollBarImageColor3`/`ScrollBarThickness` scrollbar is hidden entirely
	(`ScrollBarThickness = 0`) in favor of a thin themed track + pill thumb
	drawn on top, mirroring `Interface.Scrollbar` from the real
	`ServerStorage.ScriptingPlus` source this whole library matches:
	- same two-tone thumb (`Theme.ScrollbarThumb`/`ScrollbarThumbHover`,
	  lifted straight from its `ScrollerDefaultColor`/`ScrollerHoverColor`)
	  and track (`Theme.ScrollbarTrack`, its Sidebar's own inspected color).
	  Both the track and the thumb stay permanently visible whenever
	  scrolling is possible - only the thumb's *color* reacts to hover -
	  matching the real `Scrollbar` module, which never fades/hides either
	  one based on hover, only based on whether there's anything to scroll.
	- same `Selectable = false` on the scrolling frame (without it,
	  Roblox's own click-to-select-and-scroll-into-view GuiService
	  behavior fires on every click anywhere inside, which reads as the
	  canvas randomly jumping to wherever you clicked)
	- same dual drag wiring - a `UIDragDetector` *and* plain
	  `InputBegan`/global `UserInputService` input, both driving the same
	  scroll math. `UIDragDetector` is the primary path (matches Studio's
	  own custom scroller); manual input stays as a fallback since it's
	  the one path already proven reliable inside a `DockWidgetPluginGui`
	  elsewhere in this library (see `Hooks.usePress`'s own writeup of
	  that reliability gap).
	- same dynamically-reserved gutter: a hidden bar reserves *no* space
	  (the content genuinely gets the full width/height back), only a
	  visible one carves out room for itself - not a permanently-reserved
	  strip regardless of whether scrolling is actually possible.
	- clicking the track itself (not the thumb) jumps straight to that
	  point, same as a native OS scrollbar; wheel-driven scrolling (either
	  axis) eases in with a short tween instead of snapping instantly.

	The container itself is bordered (`Theme.Border`, rounded like `Card`)
	so its bounds read clearly even with a fully transparent fill, and its
	content sits a few pixels clear of that border on every side. Where
	both bars can appear at once, each is shortened by the other's
	thickness so they don't overlap in the shared corner.

	```luau
	const ScrollFrame = require("@components/ScrollFrame")
	const Label = require("@components/Label")

	local list = ScrollFrame({
		MaxSize = UDim2.fromOffset(240, 200),
		Label({ Text = "Row 1" }),
		Label({ Text = "Row 2" }),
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
const usePalette = require("@hooks/usePalette")
const resolveProp = require("@utils/resolveProp")

const UserInputService = game:GetService("UserInputService")

const create = fluid.create

const TWEEN = { duration = 0.15, easing = "quadOut" }

-- Matches `Interface.Frame.Advanced.Menu.Sidebar`/`Scroller` exactly (both
-- inspected directly): a 6px bar sitting 6px off the edge, 6px clear of the
-- top/bottom too, with a 20px minimum thumb length.
const BAR_THICKNESS = 6
const BAR_MARGIN = 6
const MIN_THUMB_LENGTH = 20
const CORNER_RADIUS = 3

-- Extra breathing room between the content and the border/bar on every
-- side - not part of the real ScriptingPlus geometry (that plugin's own
-- content sits flush), just makes a bordered, rounded box read cleaner.
const CONTENT_PADDING = 4

-- How far one wheel "click" moves the canvas, whether from hovering the
-- horizontal bar directly or Shift+wheel anywhere - Roblox's own wheel
-- input only ever drives the Y axis natively, so X needs this by hand.
const WHEEL_STEP = 40
const FAST_WINDOWS = 0.75
const FAST_MEMORY = 0.2

export type Direction = "X" | "Y" | "XY"

--[=[
	@interface Props
	@within ScrollFrame
	.ScrollingDirection Direction?
	.ScrollBarThickness CommonProps.UsedAs<number>?
	.Transparency CommonProps.UsedAs<number>?
	.Spacing CommonProps.UsedAs<number>?
	.MaxSize UDim2?
	.Bare boolean?
	.Ref ((scroller: ScrollingFrame) -> ())?
	.Theme Theme.Palette?

	Extends `CommonProps.CommonProps`. `ScrollingDirection` (defaults to
	"Y") picks which axis actually scrolls - read once at creation rather
	than reactively, since it decides how many custom bars exist at all (a
	structural choice, not a tweenable one, same reasoning as `Card`'s
	`AutomaticSize`). A bar only ever reserves room for itself while it's
	actually visible (content genuinely overflowing that axis) - otherwise
	the content gets that space back, same as the real Sidebar toggling
	`Main.Size` between a full and a scrollbar-reserved size. Each bar
	(and its track) is permanently visible whenever there's anything to
	scroll - hover only brightens the thumb's color, it doesn't fade
	anything in or out. Clicking the track jumps to that point; when both
	axes are active, hovering the horizontal bar and using the wheel
	scrolls X (native wheel only ever drives Y) - as does Shift+wheel
	anywhere over the content, same convention as a browser. Both jumps
	and wheel scrolling ease in with a short tween; dragging the thumb
	stays 1:1 with the mouse.
	`ScrollBarThickness` (defaults to 6px) sets the bar's fixed thickness -
	unlike Roblox's own `ScrollingFrame.ScrollBarThickness`, this only
	affects the custom overlay; the real scrollbar stays hidden either way.
	`Transparency` sets the container's own background (fully transparent
	by default, like `CardContent`). `Spacing` (defaults to
	`Constants.Spacing`) spaces stacked children apart, same token
	`Background`/`Card` use.
	`MaxSize` is read once, like `ScrollingDirection`, and expects offset
	(pixel) components - `UDim.Scale` is ignored, same as `ScrollBarThickness`.
	When set (and `Size` is left unset), the container sizes itself to fit
	its content - plus whatever room a bar would need if content grew
	enough to need one - on every scrolling axis, up to `MaxSize`; only
	once content would exceed that cap does it actually clip and start
	scrolling. This is the "shrink to content, grow to a ceiling" pattern
	(a list of 3 rows shouldn't reserve the same box as one of 300) -
	explicit `Size` still wins if both are given, and non-scrolling axes
	always just use `Size`/`MaxSize` directly since there's no "natural"
	content extent to measure there.
	`Bare` drops the border and the padding, for a list that fills a panel.
	`Ref` hands over the ScrollingFrame, to read or set its position.
	`Theme` forces a specific palette, same as `Background`/`Label`/
	`Button`/`Separator`.
]=]
export type Props = CommonProps.CommonProps & {
	ScrollingDirection: Direction?,
	ScrollBarThickness: CommonProps.UsedAs<number>?,
	Transparency: CommonProps.UsedAs<number>?,
	Spacing: CommonProps.UsedAs<number>?,
	MaxSize: UDim2?,
	Bare: boolean?,
	Ref: ((scroller: ScrollingFrame) -> ())?,
	Theme: Theme.Palette?,
}

local function includesAxis(direction: Direction, axis: "X" | "Y"): boolean
	return direction == axis or direction == "XY"
end

local function isShiftHeld(): boolean
	return UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
end

local function scrollBar(
	palette: () -> Theme.Palette,
	axis: "X" | "Y",
	thickness: fluid.UsedAs<number>?,
	getScrollingFrame: () -> ScrollingFrame?,
	windowSize: () -> Vector2,
	canvasSize: () -> Vector2,
	canvasPosition: () -> Vector2,
	otherAxisBarExists: boolean,
	animateScroll: (target: number) -> ()
)
	local hoveringBar, bindHoverBar = useHover()
	local hoveringThumb, bindHoverThumb = useHover()
	local dragging = fluid.source(false)
	local setCursor = useCursor()

	local thumbColor, thumbColorMotion = liquid.useMotion(palette().ScrollbarThumb, { start = true })

	-- The track's own rendered geometry - distinct from `windowSize` (the
	-- content viewport's size, used below for the *ratio* of visible-to-
	-- total content) since the track is a sibling of the viewport, not the
	-- same instance, and can end up a slightly different size. Sizing/
	-- positioning the thumb from the wrong one of these two was what made
	-- it able to run past the track's own visible bounds.
	local trackPixelSize = fluid.source(Vector2.new(0, 0))
	local trackPixelPosition = fluid.source(Vector2.new(0, 0))

	local function trackPixelLength(): number
		local size = trackPixelSize()
		return if axis == "Y" then size.Y else size.X
	end

	local function windowLength(): number
		local size = windowSize()
		return if axis == "Y" then size.Y else size.X
	end

	local function contentLength(): number
		local size = canvasSize()
		return if axis == "Y" then size.Y else size.X
	end

	local function maxScroll(): number
		return math.max(contentLength() - windowLength(), 0)
	end

	local function thumbLength(): number
		local track = trackPixelLength()
		local visibleFraction = windowLength() / math.max(contentLength(), 1)

		return math.clamp(visibleFraction * track, MIN_THUMB_LENGTH, math.max(track, MIN_THUMB_LENGTH))
	end

	local function thumbOffset(): number
		local max = maxScroll()
		if max <= 0 then
			return 0
		end

		local position = if axis == "Y" then canvasPosition().Y else canvasPosition().X
		local range = math.max(trackPixelLength() - thumbLength(), 1)

		return (math.clamp(position, 0, max) / max) * range
	end

	local function setScroll(value: number)
		local scrollingFrame = getScrollingFrame()
		if not scrollingFrame then
			return
		end

		local clamped = math.clamp(value, 0, maxScroll())
		scrollingFrame.CanvasPosition = if axis == "Y" then Vector2.new(scrollingFrame.CanvasPosition.X, clamped)
			else Vector2.new(clamped, scrollingFrame.CanvasPosition.Y)
	end

	fluid.effect(function()
		local current = palette()
		local active = hoveringBar() or dragging()

		thumbColorMotion:tween(if active then current.ScrollbarThumbHover else current.ScrollbarThumb, TWEEN)

		setCursor(
			if dragging() then Cursor.ClosedHand
				elseif hoveringThumb() then Cursor.OpenHand
				elseif hoveringBar() then Cursor.PointingHand
				else nil,
			dragging()
		)
	end)

	-- Shared by both drag paths below (manual input and `UIDragDetector`) -
	-- whichever one actually fires reliably in this environment drives the
	-- same scroll math either way. Dragging stays a direct 1:1 follow of
	-- the mouse (no easing) - only discrete jumps (wheel, track clicks)
	-- animate.
	local dragStartPosition = 0
	local dragStartCanvas = 0

	local function beginDragAt(position: number)
		local scrollingFrame = getScrollingFrame()
		if not scrollingFrame or maxScroll() <= 0 then
			return
		end

		dragging(true)
		dragStartPosition = position
		dragStartCanvas = if axis == "Y" then scrollingFrame.CanvasPosition.Y else scrollingFrame.CanvasPosition.X
	end

	local function continueDragAt(position: number)
		if not dragging() then
			return
		end

		local delta = position - dragStartPosition
		local range = math.max(trackPixelLength() - thumbLength(), 1)
		local scrollDelta = delta * (maxScroll() / range)

		setScroll(dragStartCanvas + scrollDelta)
	end

	local function endDrag()
		dragging(false)
	end

	local function beginManualDrag(inputPosition: number)
		local scrollingFrame = getScrollingFrame()
		if not scrollingFrame or maxScroll() <= 0 then
			return
		end

		beginDragAt(inputPosition)

		local moved: RBXScriptConnection?, released: RBXScriptConnection?, focusReleased: RBXScriptConnection?

		local function stop()
			endDrag()

			-- Guarded because an input event can reach `stop` before the
			-- later `Connect` calls have assigned their locals.
			if moved then
				moved:Disconnect()
			end

			if released then
				released:Disconnect()
			end

			if focusReleased then
				focusReleased:Disconnect()
			end
		end

		moved = UserInputService.InputChanged:Connect(function(input: InputObject)
			if input.UserInputType ~= Enum.UserInputType.MouseMovement
				and input.UserInputType ~= Enum.UserInputType.Touch then
				return
			end

			if not scrollingFrame.Parent then
				stop()
				return
			end

			continueDragAt(if axis == "Y" then input.Position.Y else input.Position.X)
		end)

		released = UserInputService.InputEnded:Connect(function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				stop()
			end
		end)

		focusReleased = UserInputService.WindowFocusReleased:Connect(stop)
	end

	-- Captured imperatively (not read via the `trackPixelSize`/
	-- `trackPixelPosition` reactive sources above) for the click handler
	-- below - that one only needs whatever the geometry actually is *at
	-- the moment of the click*, so reading the instance directly sidesteps
	-- any chance of it firing against an on-still-settling reactive value.
	local barInstance: Frame? = nil
	local bindBarRef = fluid.action(function(inst: Instance)
		barInstance = inst :: Frame
	end)

	-- Clicking the track (not the thumb) jumps straight to that point,
	-- same as a native OS scrollbar. `InputBegan` fires on the track for
	-- clicks anywhere within it, including on top of the thumb itself
	-- (they're not mutually exclusive in Roblox) - skip the jump when the
	-- click actually landed within the thumb's own current bounds so it
	-- doesn't fight with the Thumb's own drag handler.
	local function onTrackInputBegan(input: InputObject)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
			return
		end

		local bar = barInstance
		if not bar or maxScroll() <= 0 then
			return
		end

		local clickPosition = if axis == "Y" then input.Position.Y else input.Position.X
		local trackStart = if axis == "Y" then bar.AbsolutePosition.Y else bar.AbsolutePosition.X
		local localPosition = clickPosition - trackStart

		local thumbStart = thumbOffset()
		local thumbEnd = thumbStart + thumbLength()

		if localPosition >= thumbStart and localPosition <= thumbEnd then
			return
		end

		local track = math.max(if axis == "Y" then bar.AbsoluteSize.Y else bar.AbsoluteSize.X, 1)
		local fraction = math.clamp(localPosition / track, 0, 1)

		animateScroll(fraction * maxScroll())
	end

	local cornerReserve = if otherAxisBarExists then (fluid.read(thickness) or BAR_THICKNESS) + BAR_MARGIN else 0
	return create("Frame")({
		Name = if axis == "Y" then "VerticalBar" else "HorizontalBar",
		Active = true,
		AnchorPoint = if axis == "Y" then Vector2.new(1, 0) else Vector2.new(0, 1),
		Position = if axis == "Y" then UDim2.new(1, -BAR_MARGIN, 0, BAR_MARGIN)
			else UDim2.new(0, BAR_MARGIN, 1, -BAR_MARGIN),
		ZIndex = 2,
		BorderSizePixel = 0,
		-- The track is permanently, solidly visible as a groove marking
		-- where the bar lives whenever there's anything to scroll - same
		-- as the real Sidebar+Scroller, neither ever fades on hover.
		BackgroundColor3 = function()
			return palette().ScrollbarTrack
		end,
		-- Shortened by `cornerReserve` when the other axis also has a bar,
		-- so the two never overlap in the shared corner.
		Size = function()
			local t = fluid.read(thickness) or BAR_THICKNESS
			return if axis == "Y" then UDim2.new(0, t, 1, -BAR_MARGIN * 2 - cornerReserve)
				else UDim2.new(1, -BAR_MARGIN * 2 - cornerReserve, 0, t)
		end,
		Visible = function()
			return maxScroll() > 0
		end,
		bindHoverBar,
		bindBarRef,
		InputBegan = onTrackInputBegan,
		-- Wheel input only ever drives the Y axis natively - hovering the
		-- horizontal bar specifically and using the wheel scrolls X instead.
		MouseWheelForward = if axis == "X" then function()
				animateScroll(canvasPosition().X - WHEEL_STEP)
			end
			else nil,
		MouseWheelBackward = if axis == "X" then function()
				animateScroll(canvasPosition().X + WHEEL_STEP)
			end
			else nil,
		fluid.changed(
			"AbsoluteSize",
			function(size: Vector2)
				trackPixelSize(size)
			end
		),
		fluid.changed(
			"AbsolutePosition",
			function(position: Vector2)
				trackPixelPosition(position)
			end
		),
		create("UICorner")({
			CornerRadius = UDim.new(0.5, 0),
		}),
		create("TextButton")({
			Name = "Thumb",
			Active = true,
			Text = "",
			AutoButtonColor = false,
			BorderSizePixel = 0,
			BackgroundColor3 = thumbColor,
			bindHoverThumb,
			Size = function()
				local length = thumbLength()
				return if axis == "Y" then UDim2.new(1, 0, 0, length) else UDim2.new(0, length, 1, 0)
			end,
			Position = function()
				local offset = thumbOffset()
				return if axis == "Y" then UDim2.fromOffset(0, offset) else UDim2.fromOffset(offset, 0)
			end,
			InputBegan = function(input: InputObject)
				if input.UserInputType == Enum.UserInputType.MouseButton1
					or input.UserInputType == Enum.UserInputType.Touch then
					beginManualDrag(if axis == "Y" then input.Position.Y else input.Position.X)
				end
			end,
			create("UICorner")({
				CornerRadius = UDim.new(0.5, 0),
			}),
			-- Primary drag path, matching the real Scroller's own
			-- `ScrollbarDrag` - constrained to a single axis, and left in
			-- `CustomOffset` response mode since our own reactive
			-- `Position`/thumb math (driven by `CanvasPosition`) already
			-- repositions the thumb; the detector only needs to report drag
			-- state/deltas, not move anything itself.
			create("UIDragDetector")({
				Name = "ScrollbarDrag",
				DragStyle = Enum.UIDragDetectorDragStyle.TranslateLine,
				ResponseStyle = Enum.UIDragDetectorResponseStyle.CustomOffset,
				CursorIcon = Cursor.OpenHand,
				ActivatedCursorIcon = Cursor.ClosedHand,
				DragAxis = if axis == "Y" then Vector2.yAxis else Vector2.xAxis,
				DragStart = function(inputPosition: Vector2)
					beginDragAt(if axis == "Y" then inputPosition.Y else inputPosition.X)
				end,
				DragContinue = function(inputPosition: Vector2)
					continueDragAt(if axis == "Y" then inputPosition.Y else inputPosition.X)
				end,
				DragEnd = function(_inputPosition: Vector2)
					endDrag()
				end,
			}),
		}),
	})
end

--[=[
	@within ScrollFrame

	@param props ScrollFrame.Props
	@return Frame
]=]
local function ScrollFrame(props: Props)
	local palette = usePalette(props.Theme)

	local direction: Direction = props.ScrollingDirection or "Y"
	local thickness = resolveProp(props.ScrollBarThickness)
	local transparency = resolveProp(props.Transparency)
	local spacing = resolveProp(props.Spacing)
	local explicitSize = resolveProp(props.Size)
	local maxSize = props.MaxSize
	local contentPadding = if props.Bare then 0 else CONTENT_PADDING

	local hasX = includesAxis(direction, "X")
	local hasY = includesAxis(direction, "Y")
	local bothAxes = hasX and hasY

	local scrollingFrameRef: ScrollingFrame? = nil
	local bindScrollRef = fluid.action(function(inst: Instance)
		scrollingFrameRef = inst :: ScrollingFrame

		if props.Ref then
			props.Ref(inst :: ScrollingFrame)
		end
	end)

	-- `rootSize` is this whole component's own raw size (the bordered box
	-- itself - never affected by anything below it); `windowSize` is the
	-- `Viewport`'s size (see below), the actual visible content area the
	-- bars measure themselves against. Judging overflow against `rootSize`
	-- (not the already-shrunk viewport) is what keeps the reservation
	-- non-circular - it only ever shrinks the *viewport*, never the raw
	-- size it's judged against.
	local rootSize = fluid.source(Vector2.new(0, 0))
	local windowSize = fluid.source(Vector2.new(0, 0))
	local canvasSize = fluid.source(Vector2.new(0, 0))
	local canvasPosition = fluid.source(Vector2.new(0, 0))

	local function xOverflows(): boolean
		return hasX and canvasSize().X > rootSize().X
	end

	local function yOverflows(): boolean
		return hasY and canvasSize().Y > rootSize().Y
	end

	-- Extra width reserved for a *vertical* bar, extra height reserved for
	-- a *horizontal* one - each keyed off the other axis's own overflow,
	-- and each only reserved at all while actually needed; a bar that
	-- isn't visible gives that space straight back to the content. Drives
	-- `Viewport`'s own `Size` below - an actually smaller frame, not a
	-- `UIPadding` nudge, so content past that boundary is genuinely
	-- clipped (`ScrollingFrame` clips to its own bounds by default) rather
	-- than just visually offset while still rendering under the bar.
	-- One-sided (`BAR_MARGIN` once, not twice) - the bar only eats into the
	-- edge it sits against (edge gap + its own thickness), matching
	-- `ScriptingPlus`'s own `ScrollSize` reservation (`FullSize`/
	-- `ScrollSize`, inspected directly from `Interface`).
	-- Reads the *actual* `ScrollBarThickness` (not the `BAR_THICKNESS`
	-- default) so a caller-widened bar reserves enough room for itself -
	-- otherwise a thicker custom bar would just render over content that
	-- assumed the default 6px.
	local function barThickness(): number
		return fluid.read(thickness) or BAR_THICKNESS
	end

	local function chromeX(): number
		return if yOverflows() then barThickness() + BAR_MARGIN else 0
	end

	local function chromeY(): number
		return if xOverflows() then barThickness() + BAR_MARGIN else 0
	end

	-- Structural (not overflow-based) reservation for the `MaxSize` fit
	-- calculation below - that one *sets* the frame's own size, which
	-- `rootSize` above is measured from, so it can't read `chromeX`/
	-- `chromeY` without closing a feedback loop. Reserving unconditionally
	-- whenever that axis *could* scroll is the non-circular equivalent:
	-- the box comes out slightly roomier than strictly necessary when a
	-- bar never actually appears, instead of chasing its own tail. Reads
	-- `ScrollBarThickness` once here too, same reasoning as
	-- `ScrollingDirection` - both are structural, not meant to change
	-- after creation.
	local maxSizeChromeX = if hasY then barThickness() + BAR_MARGIN else 0
	local maxSizeChromeY = if hasX then barThickness() + BAR_MARGIN else 0

	-- Animated (tweened) scroll setters for one axis - shared by wheel
	-- scrolling (hovering the horizontal bar, or Shift+wheel anywhere) and
	-- track clicks, so a discrete "jump" always eases in rather than
	-- snapping. Re-anchors the motion to the *actual* current
	-- `CanvasPosition` every time (rather than trusting its own possibly-
	-- stale internal position) since dragging bypasses this motion
	-- entirely and moves `CanvasPosition` directly.
	local function makeAxisAnimator(axis: "X" | "Y"): (target: number) -> ()
		local motionValue, motion = liquid.useMotion(0, { start = true })

		fluid.effect(function()
			local scrollingFrame = scrollingFrameRef
			if not scrollingFrame then
				return
			end

			local value = motionValue()
			scrollingFrame.CanvasPosition = if axis == "Y" then Vector2.new(scrollingFrame.CanvasPosition.X, value)
				else Vector2.new(value, scrollingFrame.CanvasPosition.Y)
		end)

		return function(target: number)
			local scrollingFrame = scrollingFrameRef
			if not scrollingFrame then
				return
			end

			local current = if axis == "Y" then scrollingFrame.CanvasPosition.Y else scrollingFrame.CanvasPosition.X
			motion:setPosition(current)
			motion:tween(target, TWEEN)
		end
	end

	local animateScrollX = if hasX then makeAxisAnimator("X") else nil
	local animateScrollY = if hasY then makeAxisAnimator("Y") else nil
	local fastGoal = 0
	local fastAt = 0

	local function scrollFast(input: InputObject)
		local isAsked = input.UserInputType == Enum.UserInputType.MouseWheel
			and (input:IsModifierKeyDown(Enum.ModifierKey.Shift) or isShiftHeld())

		if not isAsked or hasX or not animateScrollY then
			return
		end

		local from = if os.clock() - fastAt < FAST_MEMORY then fastGoal else canvasPosition().Y
		local limit = math.max(canvasSize().Y - windowSize().Y, 0)

		fastAt = os.clock()
		fastGoal = math.clamp(from - input.Position.Z * windowSize().Y * FAST_WINDOWS, 0, limit)
		animateScrollY(fastGoal)
	end

	return create("Frame")({
		Name = props.Name or "ScrollFrame",
		Position = resolveProp(props.Position),
		AnchorPoint = resolveProp(props.AnchorPoint),
		LayoutOrder = resolveProp(props.LayoutOrder),
		Visible = resolveProp(props.Visible),
		ZIndex = resolveProp(props.ZIndex),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Size = function()
			local explicit = fluid.read(explicitSize)
			if explicit then
				return explicit
			end

			if not maxSize then
				return UDim2.fromScale(1, 1)
			end

			local content = canvasSize()

			local width = if hasX then math.min(content.X + maxSizeChromeX, maxSize.X.Offset) else maxSize.X.Offset
			local height = if hasY then math.min(content.Y + maxSizeChromeY, maxSize.Y.Offset) else maxSize.Y.Offset

			return UDim2.fromOffset(width, height)
		end,
		fluid.changed(
			"AbsoluteSize",
			function(size: Vector2)
				rootSize(size)
			end
		),
		create("UIStroke")({
			Color = function()
				return palette().Border
			end,
			Thickness = 1,
			Enabled = not props.Bare,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		create("UICorner")({
			CornerRadius = UDim.new(0, if props.Bare then 0 else CORNER_RADIUS),
		}),
		-- Actually sized down to make room for whichever bar is visible -
		-- not full-size-with-a-UIPadding-nudge - so the `Content`
		-- `ScrollingFrame` inside (which clips to its own bounds by
		-- default) genuinely can't render past that boundary. Inset by
		-- `CONTENT_PADDING` on every side regardless of any bar, so
		-- content never sits flush against the border or a visible bar.
		create("Frame")({
			Name = "Viewport",
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(contentPadding, contentPadding),
			Size = function()
				local raw = rootSize()
				return UDim2.fromOffset(raw.X - contentPadding * 2 - chromeX(), raw.Y - contentPadding * 2 - chromeY())
			end,
			create("ScrollingFrame")({
				Name = "Content",
				Size = UDim2.fromScale(1, 1),
				BorderSizePixel = 0,
				-- Without this, clicking anywhere inside triggers Roblox's
				-- own GuiService click-to-select-and-scroll-into-view
				-- behavior, which reads as the canvas randomly jumping to
				-- wherever you clicked - the real ScriptingPlus scroller
				-- (and Studio's own custom scroller) both turn this off too.
				Selectable = false,
				BackgroundColor3 = function()
					return palette().Background
				end,
				BackgroundTransparency = fluid.read(transparency) or 1,
				ScrollingDirection = if direction == "X" then Enum.ScrollingDirection.X
					elseif direction == "Y" then Enum.ScrollingDirection.Y
					else Enum.ScrollingDirection.XY,
				AutomaticCanvasSize = if direction == "X" then Enum.AutomaticSize.X
					elseif direction == "Y" then Enum.AutomaticSize.Y
					else Enum.AutomaticSize.XY,
				-- Only the axis actually declared `Automatic` gets computed
				-- from content - the other axis keeps whatever `CanvasSize`
				-- says, so a Y-only list (the common case) needs its X
				-- pinned to 100% of the window itself or content would be
				-- clipped to a 0-wide canvas instead of scrolling vertically.
				CanvasSize = if direction == "X" then UDim2.fromScale(0, 1)
					elseif direction == "Y" then UDim2.fromScale(1, 0)
					else UDim2.new(0, 0, 0, 0),
				ScrollBarThickness = 0,
				ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
				-- Shift+wheel anywhere over the content scrolls X, same
				-- convention as a browser. Plain wheel scrolls X too, but
				-- only once Y has nowhere left to go in that direction -
				-- e.g. once you're scrolled all the way to the bottom,
				-- continuing to scroll down spills over into X instead of
				-- doing nothing, rather than requiring Shift the moment Y
				-- maxes out. When this is the *only* scrolling axis, plain
				-- wheel always scrolls X, since native wheel would
				-- otherwise do nothing at all for an X-only frame.
				MouseWheelForward = if hasX and animateScrollX then function()
						local scrollingFrame = scrollingFrameRef
						if not scrollingFrame then
							return
						end

						if bothAxes and not isShiftHeld() and scrollingFrame.CanvasPosition.Y > 0 then
							return
						end

						animateScrollX(math.max(canvasPosition().X - WHEEL_STEP, 0))
					end
					else nil,
				MouseWheelBackward = if hasX and animateScrollX then function()
						local scrollingFrame = scrollingFrameRef
						if not scrollingFrame then
							return
						end

						local maxX = math.max(canvasSize().X - windowSize().X, 0)
						local maxY = math.max(canvasSize().Y - windowSize().Y, 0)

						if bothAxes and not isShiftHeld() and scrollingFrame.CanvasPosition.Y < maxY then
							return
						end

						animateScrollX(math.min(canvasPosition().X + WHEEL_STEP, maxX))
					end
					else nil,
				InputChanged = scrollFast,
				bindScrollRef,
				fluid.changed(
					"AbsoluteWindowSize",
					function(size: Vector2)
						windowSize(size)
					end
				),
				fluid.changed(
					"AbsoluteCanvasSize",
					function(size: Vector2)
						canvasSize(size)
					end
				),
				fluid.changed(
					"CanvasPosition",
					function(position: Vector2)
						canvasPosition(position)
					end
				),
				create("UIListLayout")({
					FillDirection = if direction == "X" then Enum.FillDirection.Horizontal
						else Enum.FillDirection.Vertical,
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, fluid.read(spacing) or Constants.Spacing),
				}),
				table.unpack(props),
			}),
		}),
		if hasY then scrollBar(
				palette,
				"Y",
				thickness,
				function()
					return scrollingFrameRef
				end,
				windowSize,
				canvasSize,
				canvasPosition,
				bothAxes,
				animateScrollY :: (target: number) -> ()
			)
			else nil,
		if hasX then scrollBar(
				palette,
				"X",
				thickness,
				function()
					return scrollingFrameRef
				end,
				windowSize,
				canvasSize,
				canvasPosition,
				bothAxes,
				animateScrollX :: (target: number) -> ()
			)
			else nil,
	})
end

return ScrollFrame
