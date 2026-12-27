--[=[
	@class Resizable

	Panels side by side, or stacked, with a handle between them to share the
	room. A panel stops at its minimum, then hides once the pointer goes past half of
	it; drag the handle back to show it again. Double-click a handle to give back the
	sizes it started with. Nest one in another for a grid: the corner where two
	handles meet drags both.

	```luau
	Resizable({
		Panels = {
			{ Size = 0.3, MinSize = 120, Render = Sidebar },
			{ Render = Preview },
		},
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Cursor = require("@config/Cursor")
const Theme = require("@config/Theme")
const ResizableContext = require("@contexts/ResizableContext")

const useAnimation = require("@hooks/useAnimation")
const useCursor = require("@hooks/useCursor")
const useDrag = require("@hooks/useDrag")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const forValues = require("@utils/forValues")
const layoutProps = require("@utils/layoutProps")

const create = fluid.create

const HANDLE_SIZE = 9
const LINE_SIZE = 1
const LINE_ACTIVE = 2
const CORNER_SIZE = 15
const DEFAULT_MIN = 60
const DOUBLE_CLICK = 0.35

--[=[
	@interface Panel
	@within Resizable
	.Render () -> any
	.Size number?
	.MinSize number?
	.Collapsible boolean?

	`Size` is a share of the whole from 0 to 1; the panels without one split what
	is left. `MinSize` (defaults to 60) is in pixels, and still holds when the
	window shrinks. `Collapsible` (defaults to `true`) lets the panel hide when it
	is dragged under half of `MinSize`; with a `Size` of 0 it starts hidden.
]=]
export type Panel = {
	Render: () -> any,
	Size: number?,
	MinSize: number?,
	Collapsible: boolean?,
}

--[=[
	@interface Props
	@within Resizable
	.Panels { Panel }
	.Orientation ("Horizontal" | "Vertical")?
	.Resized ((sizes: { number }) -> ())?
	.Theme Theme.Palette?

	`Resized` is called when a handle is let go, with the share of each panel, to
	save them and pass them back as `Size` next time. A hidden panel has 0.
]=]
export type Props = CommonProps.CommonProps & {
	Panels: { Panel },
	Orientation: ("Horizontal" | "Vertical")?,
	Resized: ((sizes: { number }) -> ())?,
	Theme: Theme.Palette?,
}

local function getInitialSizes(panels: { Panel }): { number }
	local claimed = 0
	local flexible = 0

	for _, panel in panels do
		if panel.Size then
			claimed += panel.Size
		else
			flexible += 1
		end
	end

	local share = if flexible > 0 then math.max(1 - claimed, 0) / flexible else 0
	local total = claimed + share * flexible
	local sizes = {}

	for index, panel in panels do
		sizes[index] = (panel.Size or share) / total
	end

	return sizes
end

local function canCollapse(panel: Panel): boolean
	return panel.Collapsible ~= false
end

local function getMinSize(panel: Panel): number
	return panel.MinSize or DEFAULT_MIN
end

local function snap(panel: Panel, size: number): number
	local minSize = getMinSize(panel)
	if size >= minSize then
		return size
	end

	return if canCollapse(panel) and size < minSize / 2 then 0 else minSize
end

local function fitSizes(panels: { Panel }, sizes: { number }, room: number): { number }
	local mins = {}
	local totalMin = 0

	for index, panel in panels do
		local hidden = sizes[index] == 0 and canCollapse(panel)
		mins[index] = if hidden then 0 else getMinSize(panel) / room
		totalMin += mins[index]
	end

	local result = table.clone(sizes)

	if totalMin >= 1 then
		for index, min in mins do
			result[index] = min / totalMin
		end

		return result
	end

	local locked: { [number]: boolean } = {}
	local changed = true

	while changed do
		changed = false

		local free = 1
		local claimed = 0

		for index, size in sizes do
			if locked[index] then
				free -= mins[index]
			else
				claimed += size
			end
		end

		for index, size in sizes do
			if locked[index] then
				continue
			end

			result[index] = if claimed > 0 then size * free / claimed else 0

			if result[index] < mins[index] then
				result[index] = mins[index]
				locked[index] = true
				changed = true
			end
		end
	end

	return result
end

--[=[
	@within Resizable

	@param props Resizable.Props
	@return Frame
]=]
local function Resizable(props: Props)
	local palette = usePalette(props.Theme)

	local vertical = props.Orientation == "Vertical"
	local initialSizes = getInitialSizes(props.Panels)
	local sizes = fluid.source(initialSizes)
	local edges = ResizableContext.Consume()
	local length = fluid.source(0)
	local handleRoom = LINE_SIZE * (#props.Panels - 1)

	local shown = fluid.derive(function()
		local room = length() - handleRoom
		return if room > 0 then fitSizes(props.Panels, sizes(), room) else sizes()
	end)

	local function getStart(index: number): number
		local start = 0
		for other = 1, index - 1 do
			start += shown()[other]
		end

		return start
	end

	local function toUDim2(scale: number, offset: number): UDim2
		return if vertical then UDim2.new(0, 0, scale, offset) else UDim2.new(scale, offset, 0, 0)
	end

	local function toSize(scale: number, offset: number): UDim2
		return if vertical then UDim2.new(1, 0, scale, offset) else UDim2.new(scale, offset, 1, 0)
	end

	local function resize(index: number, before: number, total: number)
		local room = math.max(length() - handleRoom, 1)
		local first = props.Panels[index]
		local second = props.Panels[index + 1]
		local available = total * room
		local size = math.clamp(before * room, 0, available)

		if getMinSize(first) + getMinSize(second) <= available then
			size = snap(first, size)
			size = available - snap(second, available - size)
		elseif size < available / 2 and canCollapse(first) then
			size = 0
		elseif size >= available / 2 and canCollapse(second) then
			size = available
		else
			return
		end

		local nextSizes = table.clone(shown())
		nextSizes[index] = size / room
		nextSizes[index + 1] = if size == available then 0 else total - nextSizes[index]
		sizes(nextSizes)
	end

	local function Corner(own: ResizableContext.Handle, other: ResizableContext.Handle, origin: () -> Vector2)
		local hovering, bindHover = useHover()
		local setCursor = useCursor()

		local dragging, bindDrag = useDrag({
			Began = function(position)
				own.Begin(position)
				other.Begin(position)
			end,
			Moved = function(position)
				own.Move(position)
				other.Move(position)
			end,
			Ended = function()
				own.End()
				other.End()
			end,
		})

		local active = fluid.derive(function()
			return hovering() or dragging()
		end)

		fluid.effect(function()
			own.Cornered(active())
			other.Cornered(active())
			setCursor(if active() then Cursor.SizeAll else nil, dragging())
		end)

		fluid.cleanup(function()
			own.Cornered(false)
			other.Cornered(false)
		end)

		return create("Frame")({
			Name = "Corner",
			Active = true,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = function()
				local along = other.Center() - origin()
				return if vertical then UDim2.new(0, along.X, 0.5, 0) else UDim2.new(0.5, 0, 0, along.Y)
			end,
			Size = UDim2.fromOffset(CORNER_SIZE, CORNER_SIZE),
			BackgroundTransparency = 1,
			ZIndex = 2,
			bindHover,
			bindDrag,
		})
	end

	local function Handle(index: number): (Frame, ResizableContext.Handle)
		local hovering, bindHover = useHover()
		local setCursor = useCursor()

		local corners = fluid.source({} :: { ResizableContext.Handle })
		local cornered = fluid.source(false)
		local moving = fluid.source(false)
		local origin = fluid.source(Vector2.zero)
		local extent = fluid.source(Vector2.zero)

		local startPointer = 0
		local startSize = 0
		local lastPress = 0

		local function toAxis(position: Vector2): number
			return if vertical then position.Y else position.X
		end

		local function toVector(along: number): Vector2
			return if vertical then Vector2.new(0, along) else Vector2.new(along, 0)
		end

		local function getOffset(): number
			return LINE_SIZE * (index - 1) - (HANDLE_SIZE - LINE_SIZE) / 2
		end

		local inset = fluid.derive(function()
			local position = getStart(index + 1) * (length() - handleRoom) + getOffset()
			return math.clamp(position, 0, math.max(length() - HANDLE_SIZE, 0)) - position
		end)

		local function setCorners(update: (list: { ResizableContext.Handle }) -> ())
			fluid.untrack(function()
				local nextCorners = table.clone(corners())
				update(nextCorners)
				corners(nextCorners)
			end)
		end

		local handle: ResizableContext.Handle = {
			Begin = function(pointer)
				local now = os.clock()
				if now - lastPress < DOUBLE_CLICK then
					local total = shown()[index] + shown()[index + 1]
					local initial = initialSizes[index] + initialSizes[index + 1]
					resize(index, total * initialSizes[index] / initial, total)
				end

				lastPress = now
				startPointer = toAxis(pointer)
				startSize = shown()[index]
				moving(true)
			end,
			Move = function(pointer)
				local distance = toAxis(pointer) - startPointer
				if distance == 0 then
					return
				end

				local delta = distance / math.max(length() - handleRoom, 1)
				resize(index, startSize + delta, shown()[index] + shown()[index + 1])
			end,
			End = function()
				moving(false)

				if props.Resized then
					props.Resized(table.clone(shown()))
				end
			end,
			Center = function()
				return origin() + extent() / 2 - toVector(inset())
			end,
			Cornered = cornered,
			Attach = function(other)
				setCorners(function(list)
					table.insert(list, other)
				end)

				return function()
					setCorners(function(list)
						local position = table.find(list, other)
						if position then
							table.remove(list, position)
						end
					end)
				end
			end,
		}

		local _, bindDrag = useDrag({
			Enabled = function()
				return not cornered()
			end,
			Began = handle.Begin,
			Moved = handle.Move,
			Ended = handle.End,
		})

		local color = useAnimation(function()
			return if moving() or cornered() or hovering() then palette().Selected else palette().Border
		end)

		fluid.effect(function()
			local active = (hovering() or moving()) and not cornered()
			setCursor(if not active then nil elseif vertical then Cursor.SplitNS else Cursor.SplitEW, moving())
		end)

		local frame = create("Frame")({
			Name = `Handle{index}`,
			Active = true,
			Position = function()
				local start = getStart(index + 1)
				return toUDim2(start, -handleRoom * start + getOffset() + inset())
			end,
			Size = toSize(0, HANDLE_SIZE),
			BackgroundTransparency = 1,
			ZIndex = 2,
			bindHover,
			bindDrag,
			fluid.changed("AbsolutePosition", origin),
			fluid.changed("AbsoluteSize", extent),
			create("Frame")({
				Name = "Line",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = function()
					local along = toVector(-inset())
					return UDim2.new(0.5, along.X, 0.5, along.Y)
				end,
				Size = function()
					local active = moving() or cornered() or hovering()
					return toSize(0, if active then LINE_ACTIVE else LINE_SIZE)
				end,
				BackgroundColor3 = color,
				BorderSizePixel = 0,
			}),
			forValues(
				corners,
				function(other)
					return Corner(handle, other, origin)
				end
			),
		})

		const before = if vertical then edges.Left else edges.Top
		const after = if vertical then edges.Right else edges.Bottom

		if before then
			fluid.cleanup(before.Attach(handle))
		end

		if after then
			fluid.cleanup(after.Attach(handle))
		end

		return frame, handle
	end

	local handles: { ResizableContext.Handle } = {}
	local handleFrames: { Frame } = {}

	for index = 1, #props.Panels - 1 do
		handleFrames[index], handles[index] = Handle(index)
	end

	local function getEdges(index: number): ResizableContext.Edges
		local before = handles[index - 1]
		local after = handles[index]

		if vertical then
			return {
				Left = edges.Left,
				Right = edges.Right,
				Top = before or edges.Top,
				Bottom = after or edges.Bottom,
			}
		end

		return {
			Left = before or edges.Left,
			Right = after or edges.Right,
			Top = edges.Top,
			Bottom = edges.Bottom,
		}
	end

	local content = {}
	for index, panel in props.Panels do
		table.insert(
			content,
			create("Frame")({
				Name = `Panel{index}`,
				Position = function()
					local start = getStart(index)
					return toUDim2(start, -handleRoom * start + LINE_SIZE * (index - 1))
				end,
				Size = function()
					local share = shown()[index]
					return toSize(share, -handleRoom * share)
				end,
				BackgroundTransparency = 1,
				ClipsDescendants = true,
				Visible = function()
					return shown()[index] > 0
				end,
				ResizableContext.Provide(getEdges(index), panel.Render),
			})
		)
	end

	return create("Frame")({
		layoutProps(props, "Resizable", UDim2.fromScale(1, 1)),
		BackgroundTransparency = 1,
		fluid.changed(
			"AbsoluteSize",
			function(size: Vector2)
				length(if vertical then size.Y else size.X)
			end
		),
		content,
		handleFrames,
		childrenOf(props),
	})
end

return Resizable
