--[=[
	@class Popover

	Floating panel attached to whatever it is dropped in. It draws above the
	rest of the page, picks the side that has room, follows its anchor when the
	page scrolls, and closes on a click outside. `Dropdown`, `Combobox`,
	`DatePicker`, `ColorPicker`, `Tooltip` and `HoverCard` are built on it.

	```luau
	local open = fluid.source(false)

	Button({
		Text = "Options",
		Activated = function()
			open(true)
		end,
		Popover({
			Open = open,
			Dismissed = function()
				open(false)
			end,
			Render = function()
				return Label({ Text = "Hello" })
			end,
		}),
	})
	```
]=]

const fluid = require("@pkg/fluid")

const Theme = require("@config/Theme")

const useFrame = require("@hooks/useFrame")
const useOverlay = require("@hooks/useOverlay")

const Panel = require("@components/Panel")

const create = fluid.create

const GAP = 4
const EDGE = 4

export type Side = "Top" | "Bottom" | "Left" | "Right"
export type Align = "Start" | "Center" | "End"

const OPPOSITE: { [Side]: Side } = {
	Top = "Bottom",
	Bottom = "Top",
	Left = "Right",
	Right = "Left",
}

const PANEL_ANCHOR: { [Side]: Vector2 } = {
	Top = Vector2.new(0.5, 1),
	Bottom = Vector2.new(0.5, 0),
	Left = Vector2.new(1, 0.5),
	Right = Vector2.new(0, 0.5),
}

--[=[
	@interface Props
	@within Popover
	.Open () -> boolean
	.Render () -> any
	.Dismissed (() -> ())?
	.Anchor (() -> GuiObject?)?
	.Point (() -> Vector2)?
	.Side Side?
	.Align Align?
	.Gap number?
	.Padding number?
	.Spacing number?
	.Fill ("Surface" | "Background")?
	.Width (number | "Anchor")?
	.MinWidth number?
	.Passive boolean?
	.Hovering ((hovering: boolean) -> ())?
	.Name string?
	.Theme Theme.Palette?

	`Render` builds the content the first time the popover opens; it is kept
	afterwards. `Dismissed` is called on a click outside or on Escape, and has to
	turn `Open` off. A `Passive` popover, like a tooltip, lets clicks through.

	`Side` (defaults to "Bottom") is where it goes when there is room, `Align`
	(defaults to "Start") how it lines up with the anchor, `Width` a fixed width
	or "Anchor" to copy the anchor's, no narrower than `MinWidth`. `Anchor` attaches it to something else than
	its parent, `Point` to a position in the window, such as the pointer.
]=]
export type Props = {
	Open: () -> boolean,
	Render: (getBounds: () -> Vector2) -> any,
	Dismissed: (() -> ())?,
	Anchor: (() -> GuiObject?)?,
	Point: (() -> Vector2)?,
	Side: Side?,
	Align: Align?,
	Gap: number?,
	Padding: number?,
	Spacing: number?,
	Fill: ("Surface" | "Background")?,
	Width: (number | "Anchor")?,
	MinWidth: number?,
	Reserve: (() -> number)?,
	Offset: number?,
	Overlaps: boolean?,
	Passive: boolean?,
	Hovering: ((hovering: boolean) -> ())?,
	Name: string?,
	Theme: Theme.Palette?,
}

local function isVertical(side: Side): boolean
	return side == "Top" or side == "Bottom"
end

local function getRoom(side: Side, position: Vector2, size: Vector2, bounds: Vector2): number
	return if side == "Top" then position.Y
		elseif side == "Bottom" then bounds.Y - position.Y - size.Y
		elseif side == "Left" then position.X
		else bounds.X - position.X - size.X
end

local function clampAxis(start: number, size: number, bounds: number): number
	return math.clamp(start, EDGE, math.max(bounds - size - EDGE, EDGE))
end

local function alignAxis(align: Align, start: number, length: number, size: number, bounds: number): number
	local offset = if align == "Start" then 0 elseif align == "End" then length - size else (length - size) / 2
	return math.clamp(start + offset, EDGE, math.max(bounds - size - EDGE, EDGE))
end

--[=[
	@within Popover

	@param props Popover.Props
	@return Folder
]=]
local function Popover(props: Props): Folder
	local preferred: Side = props.Side or "Bottom"
	local align: Align = props.Align or "Start"
	local gap = props.Gap or GAP

	return useOverlay({
		Name = props.Name or "Popover",
		Open = props.Open,
		Escape = props.Dismissed,
		Covers = not props.Passive,
		Build = function(overlay)
			local side = fluid.source(preferred)
			local topLeft = fluid.source(Vector2.zero)
			local contentSize = fluid.source(Vector2.zero)
			local anchorWidth = fluid.source(0)

			local function place()
				local anchor = if props.Anchor then props.Anchor() else overlay.Anchor()
				if not anchor then
					return
				end

				local bounds = overlay.Size()
				local origin = if props.Point then props.Point() else anchor.AbsolutePosition
				local position = origin - overlay.Position()
				local anchorSize = if props.Point then Vector2.zero else anchor.AbsoluteSize
				local size = contentSize()

				anchorWidth(anchorSize.X)

				local needed = (if isVertical(preferred) then size.Y else size.X) + gap + EDGE
				local room = getRoom(preferred, position, anchorSize, bounds)
				local otherRoom = getRoom(OPPOSITE[preferred], position, anchorSize, bounds)
				local flips = room < needed and otherRoom > (if props.Overlaps then needed else room)
				local chosen = if flips then OPPOSITE[preferred] else preferred
				local reserve = if props.Reserve then props.Reserve() else 0
				local free = alignAxis(align, position.X, anchorSize.X, size.X, bounds.X)

				if free >= reserve + EDGE then
					reserve = 0
				end

				side(chosen)

				if isVertical(chosen) then
					local y = if chosen == "Bottom" then position.Y + anchorSize.Y + gap else position.Y - size.Y - gap

					topLeft(
						Vector2.new(
							alignAxis(align, position.X, anchorSize.X, size.X, bounds.X - reserve),
							if props.Point or not props.Passive then clampAxis(y, size.Y, bounds.Y) else y
						)
					)
				else
					local x = if chosen == "Right" then position.X + anchorSize.X + gap else position.X - size.X - gap

					topLeft(
						Vector2.new(
							if props.Overlaps then clampAxis(x, size.X, bounds.X) else x,
							alignAxis(align, position.Y + (props.Offset or 0), anchorSize.Y, size.Y, bounds.Y)
						)
					)
				end
			end

			useFrame(
				function()
					return props.Open() or overlay.Alpha() > 0
				end,
				place
			)

			local function panelPosition(): UDim2
				local origin = topLeft() + contentSize() * PANEL_ANCHOR[side()]
				return UDim2.fromOffset(origin.X, origin.Y)
			end

			return {
				create("TextButton")({
					Name = "Dismiss",
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					Text = "",
					AutoButtonColor = false,
					Visible = function()
						return not props.Passive and props.Open()
					end,
					MouseButton1Down = function()
						if props.Dismissed then
							props.Dismissed()
						end
					end,
				}),
				Panel({
					Alpha = overlay.Alpha,
					Position = panelPosition,
					AnchorPoint = function()
						return PANEL_ANCHOR[side()]
					end,
					Width = if props.Width then function()
							local width = if props.Width == "Anchor" then anchorWidth() else props.Width :: number
							return math.max(width, props.MinWidth or 0)
						end
						else nil,
					Fill = props.Fill,
					Padding = props.Padding,
					Spacing = props.Spacing,
					Active = not props.Passive,
					Hovering = props.Hovering,
					Measured = contentSize,
					Theme = props.Theme,
					Render = function()
						return props.Render(overlay.Size)
					end,
				}),
			}
		end,
	})
end

return Popover
