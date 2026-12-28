--[=[
	@class VirtualList

	Scrolling list that only builds the rows on screen and reuses them while it
	scrolls, so ten thousand items cost the same as thirty. `TreeView` and
	`LogView` sit on it.

	```lua
	VirtualList({
		Items = names,
		RowHeight = 22,
		Render = function(item)
			return Label({ Text = item })
		end,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Theme = require("@config/Theme")

const childrenOf = require("@utils/childrenOf")
const forValues = require("@utils/forValues")
const layoutProps = require("@utils/layoutProps")
const resolveProp = require("@utils/resolveProp")

const Label = require("@components/Label")
const ScrollFrame = require("@components/ScrollFrame")

const create = fluid.create

const ROW_HEIGHT = 22
const EMPTY_HEIGHT = 40
const EMPTY_MARGIN = 12
const STICK_MARGIN = 4
const NO_TOPS = {}
const BUFFER = 4

--[=[
	@interface Controller
	@within VirtualList
	.ScrollTo (index: number, margin: number?) -> ()
	.ScrollBy (pixels: number) -> ()
	.GetOffset () -> number
	.GetWidth () -> number
	.IndexAt (position: Vector2) -> number
	.Contains (position: Vector2) -> boolean
	.Hold () -> ()

	`ScrollTo` moves just enough to show the row, and keeps `margin` pixels free over it.
	`GetOffset` is how far the list is scrolled and `GetWidth` the width of its rows, as
	fluid values. `IndexAt` turns a position in
	the window into a row number, which can be past the last one. `Hold` stops following
	the last item until the list is scrolled to its end again.
]=]
export type Controller = {
	ScrollTo: (index: number, margin: number?) -> (),
	ScrollBy: (pixels: number) -> (),
	GetOffset: () -> number,
	GetWidth: () -> number,
	IndexAt: (position: Vector2) -> number,
	Contains: (position: Vector2) -> boolean,
	Hold: () -> (),
}

--[=[
	@interface Props
	@within VirtualList
	.Items CommonProps.UsedAs<{ T }>
	.Render (item: () -> T?, index: () -> number) -> any
	.RowHeight number?
	.GetHeight ((item: T) -> number)?
	.StickToBottom boolean?
	.Trim (() -> number)? -- pixels to take from the bottom, while rows fold
	.Clips ((index: number) -> boolean)? -- the rows that cut what goes out of them
	.EmptyText CommonProps.UsedAs<string>?
	.Ref ((controller: Controller) -> ())?
	.Theme Theme.Palette?

	Extends `CommonProps.CommonProps`. `Render` is called once per row on screen,
	not per item: read `item()` inside the properties, because the same row shows
	another item after a scroll. It is `nil` in a row that has nothing to show. A frozen
	table updates its row only when another one takes its place.

	`GetHeight` gives rows of different heights, and can read sources. `RowHeight` is
	then the smallest one, which says how many rows to build.

	`StickToBottom` follows the last item as long as the list is scrolled to the
	end. Children are placed over the rows and scroll with them.
]=]
export type Props = CommonProps.CommonProps & {
	Items: CommonProps.UsedAs<{ any }>,
	Render: (item: () -> any, index: () -> number) -> any,
	RowHeight: number?,
	GetHeight: ((item: any) -> number)?,
	StickToBottom: boolean?,
	Trim: (() -> number)?,
	Clips: ((index: number) -> boolean)?,
	EmptyText: CommonProps.UsedAs<string>?,
	Ref: ((controller: Controller) -> ())?,
	Theme: Theme.Palette?,
}

--[=[
	@within VirtualList

	@param props VirtualList.Props
	@return Frame
]=]
local function VirtualList(props: Props)
	local items = resolveProp(props.Items) :: any
	local emptyText = resolveProp(props.EmptyText)
	local rowHeight = props.RowHeight or ROW_HEIGHT

	local scroller: ScrollingFrame? = nil
	local offset = fluid.source(0)
	local window = fluid.source(0)
	local width = fluid.source(0)
	local stuck = true

	local count = fluid.derive(function()
		return #fluid.read(items)
	end)

	local tops = fluid.derive(function(): { number }
		local getHeight = props.GetHeight
		if not getHeight then
			return NO_TOPS
		end

		local list: { number } = { 0 }
		local top = 0

		for index, item in fluid.read(items) do
			top += getHeight(item)
			list[index + 1] = top
		end

		return list
	end)

	local function getTop(index: number): number
		if not props.GetHeight then
			return (index - 1) * rowHeight
		end

		local list = tops()
		return list[math.min(index, #list)]
	end

	local function getTotal(): number
		return getTop(count() + 1) - (if props.Trim then props.Trim() else 0)
	end

	local function findIndex(position: number): number
		if not props.GetHeight then
			return position // rowHeight + 1
		end

		local list = tops()
		local low, high = 1, #list

		while low < high do
			local middle = (low + high + 1) // 2
			if list[middle] <= position then
				low = middle
			else
				high = middle - 1
			end
		end

		return low
	end

	local first = fluid.derive(function()
		return math.max(findIndex(offset()) - BUFFER, 1)
	end)

	local slots = fluid.derive(function()
		local list: { number } = {}
		for slot = 1, math.ceil(window() / rowHeight) + 1 + BUFFER * 2 do
			list[slot] = slot
		end

		return list
	end)

	local function scrollToEnd()
		if scroller then
			scroller.CanvasPosition = Vector2.new(0, math.max(getTotal() - scroller.AbsoluteWindowSize.Y, 0))
		end
	end

	local function bindScroller(frame: ScrollingFrame)
		scroller = frame

		local lastPosition = 0
		local lastHeight = 0
		local lastCanvas = 0

		local function measure()
			window(frame.AbsoluteWindowSize.Y)
			width(frame.AbsoluteWindowSize.X)

			if props.StickToBottom and stuck then
				scrollToEnd()
			end
		end

		fluid.cleanup(frame:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(measure))
		fluid.cleanup(frame:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(measure))

		fluid.cleanup(
			frame:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
				local position = frame.CanvasPosition.Y
				local height = frame.AbsoluteWindowSize.Y
				local canvas = frame.AbsoluteCanvasSize.Y
				local isResized = height ~= lastHeight or canvas ~= lastCanvas

				offset(math.max(position, 0))

				if position + height >= canvas - STICK_MARGIN then
					stuck = true
				elseif position < lastPosition and not isResized then
					stuck = false
				end

				lastPosition = position
				lastHeight = height
				lastCanvas = canvas
			end)
		)

		fluid.effect(function()
			local limit = math.max(getTotal() - window(), 0)
			if frame.CanvasPosition.Y > limit then
				frame.CanvasPosition = Vector2.new(0, limit)
				offset(limit)
			end
		end)

		measure()
	end

	if props.Ref then
		props.Ref({
			GetOffset = offset,
			GetWidth = width,
			ScrollBy = function(pixels)
				local frame = scroller
				if frame then
					local limit = math.max(getTotal() - frame.AbsoluteWindowSize.Y, 0)
					frame.CanvasPosition = Vector2.new(0, math.clamp(frame.CanvasPosition.Y + pixels, 0, limit))
				end
			end,
			ScrollTo = function(index, margin)
				local frame = scroller
				if not frame then
					return
				end

				local top = math.max(getTop(index) - (margin or 0), 0)
				local bottom = getTop(index + 1)
				local position = frame.CanvasPosition.Y
				local height = frame.AbsoluteWindowSize.Y

				if top < position or bottom - top > height then
					frame.CanvasPosition = Vector2.new(0, top)
				elseif bottom > position + height then
					frame.CanvasPosition = Vector2.new(0, bottom - height)
				end
			end,
			IndexAt = function(position)
				local frame = scroller
				if not frame then
					return 0
				end

				return findIndex(position.Y - frame.AbsolutePosition.Y + frame.CanvasPosition.Y)
			end,
			Hold = function()
				stuck = false
			end,
			Contains = function(position)
				local frame = scroller
				if not frame then
					return false
				end

				local relative = position - frame.AbsolutePosition
				local size = frame.AbsoluteWindowSize

				return relative.X >= 0 and relative.Y >= 0 and relative.X <= size.X and relative.Y <= size.Y
			end,
		})
	end

	local function Slot(slot: number)
		local index = fluid.derive(function()
			local start = first()
			return start + (slot - start) % #slots()
		end)

		local item = fluid.derive(function(): any
			return fluid.read(items)[index()]
		end)

		return create("Frame")({
			Name = "Row",
			Position = function()
				return UDim2.fromOffset(0, getTop(index()))
			end,
			Size = if props.GetHeight then function()
					return UDim2.new(1, 0, 0, getTop(index() + 1) - getTop(index()))
				end
				else UDim2.new(1, 0, 0, rowHeight),
			BackgroundTransparency = 1,
			ClipsDescendants = if props.Clips then function()
					return props.Clips(index())
				end
				else false,
			Visible = function()
				return index() <= count()
			end,
			props.Render(item, index),
		})
	end

	return create("Frame")({
		layoutProps(props, "VirtualList", UDim2.fromScale(1, 1)),
		BackgroundTransparency = 1,
		ScrollFrame(
			{
				Bare = true,
				Spacing = 0,
				Theme = props.Theme,
				Ref = bindScroller,
				create("Frame")({
					Name = "Rows",
					Size = function()
						return UDim2.new(1, 0, 0, getTotal())
					end,
					BackgroundTransparency = 1,
					forValues(slots, Slot),
					childrenOf(props),
				}),
			} :: any
		),
		Label({
			Name = "Empty",
			Position = UDim2.fromOffset(EMPTY_MARGIN, 0),
			Size = UDim2.new(1, -EMPTY_MARGIN * 2, 0, EMPTY_HEIGHT),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true,
			Text = function()
				return fluid.read(emptyText) or ""
			end,
			TextColor = "Muted",
			Visible = function()
				return count() == 0
			end,
			Theme = props.Theme,
		}),
	})
end

return VirtualList
