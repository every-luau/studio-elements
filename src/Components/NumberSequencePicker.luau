--[=[
	@class NumberSequencePicker

	Graph editor for a `NumberSequence`, such as the size or the transparency of
	a particle over its life. Click the graph to add a point, drag it, right-click
	it to remove it. The fields under the graph edit the selected point.

	```luau
	NumberSequencePicker({
		Value = size,
		Max = 10,
		Changed = size,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Cursor = require("@config/Cursor")
const Icons = require("@config/Icons")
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
const placePoint = require("@utils/placePoint")
const resolveProp = require("@utils/resolveProp")

const NumericInput = require("@components/NumericInput")

const create = fluid.create

const HEIGHT = 170
const INSET = 10
const POINT_SIZE = 10
const HIT_SIZE = 18
const LINE_THICKNESS = 2
const FOOTER_HEIGHT = Constants.ControlHeight
const MAX_POINTS = 20
const MIN_GAP = 0.001
const GRID_STEPS = 4
const LABEL_WIDTH = 34

--[=[
	@interface Props
	@within NumberSequencePicker
	.Value CommonProps.UsedAs<NumberSequence>
	.Min number?
	.Max number?
	.Disabled CommonProps.UsedAs<boolean>?
	.Changed ((sequence: NumberSequence) -> ())?
	.Committed ((sequence: NumberSequence) -> ())?
	.Theme Theme.Palette?

	The graph goes from `Min` to `Max` (defaults to 0 and 1). The first and last
	points stay at the ends of the time axis and cannot be removed, and a
	sequence holds 20 points at most, both rules of `NumberSequence` itself. The
	envelope of each point is kept as it is.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<NumberSequence>,
	Min: number?,
	Max: number?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Changed: ((sequence: NumberSequence) -> ())?,
	Committed: ((sequence: NumberSequence) -> ())?,
	Theme: Theme.Palette?,
}

type Point = {
	Id: number,
	Time: number,
	Value: number,
	Envelope: number,
}

local function toSequence(points: { Point }): NumberSequence
	local keypoints = {}
	for _, point in points do
		table.insert(keypoints, NumberSequenceKeypoint.new(point.Time, point.Value, point.Envelope))
	end

	return NumberSequence.new(keypoints)
end

--[=[
	@within NumberSequencePicker

	@param props NumberSequencePicker.Props
	@return Frame
]=]
local function NumberSequencePicker(props: Props)
	local palette = usePalette(props.Theme)

	local value = resolveProp(props.Value) :: any
	local disabled = resolveProp(props.Disabled)
	local min = props.Min or 0
	local max = props.Max or 1

	local nextId = 0
	local points = fluid.source({} :: { Point })
	local selectedId = fluid.source(0)
	local draggingId = fluid.source(0)
	local graphSize = fluid.source(Vector2.zero)
	local plot: Frame? = nil

	local function isDisabled(): boolean
		return fluid.read(disabled) == true
	end

	local function createId(): number
		nextId += 1
		return nextId
	end

	fluid.effect(function()
		local sequence: NumberSequence = fluid.read(value)
		local current = fluid.untrack(points)

		if #current > 0 and toSequence(current) == sequence then
			return
		end

		local nextPoints = {}
		for index, keypoint in sequence.Keypoints do
			table.insert(
				nextPoints,
				{
					Id = if current[index] then current[index].Id else createId(),
					Time = keypoint.Time,
					Value = keypoint.Value,
					Envelope = keypoint.Envelope,
				}
			)
		end

		points(nextPoints)
	end)

	local ids = fluid.derive(function()
		local list = {}
		for _, point in points() do
			table.insert(list, point.Id)
		end

		return list
	end)

	local function findIndex(id: number): number?
		for index, point in points() do
			if point.Id == id then
				return index
			end
		end

		return nil
	end

	local function setPoints(nextPoints: { Point })
		points(nextPoints)

		if props.Changed then
			props.Changed(toSequence(nextPoints))
		end
	end

	local function commit()
		if props.Committed then
			props.Committed(toSequence(points()))
		end
	end

	local function movePoint(id: number, time: number, amount: number)
		local index = findIndex(id)
		if not index or isDisabled() then
			return
		end

		local current = points()
		local isEnd = index == 1 or index == #current
		local nextPoints = table.clone(current)
		local moved = table.clone(current[index])

		moved.Value = math.clamp(amount, min, max)

		moved.Envelope = math.min(moved.Envelope, moved.Value - min, max - moved.Value)

		if isEnd then
			nextPoints[index] = moved
			setPoints(nextPoints)

			return
		end

		table.remove(nextPoints, index)
		moved.Time = time

		local placed = placePoint(nextPoints, moved)
		if placed then
			setPoints(placed)
		end
	end

	local function removePoint(id: number)
		local index = findIndex(id)
		if not index or index == 1 or index == #points() or isDisabled() then
			return
		end

		local nextPoints = table.clone(points())
		table.remove(nextPoints, index)
		selectedId(nextPoints[index - 1].Id)
		setPoints(nextPoints)
		commit()
	end

	local function addPoint(time: number, amount: number): number?
		local current = points()
		if #current >= MAX_POINTS then
			return nil
		end

		for index = 2, #current do
			if time > current[index - 1].Time + MIN_GAP and time < current[index].Time - MIN_GAP then
				local id = createId()
				local nextPoints = table.clone(current)

				table.insert(nextPoints, index, { Id = id, Time = time, Value = amount, Envelope = 0 })
				setPoints(nextPoints)

				return id
			end
		end

		return nil
	end

	local function toPoint(position: Vector2): (number, number)
		if not plot then
			return 0, 0
		end

		local alpha = (position - plot.AbsolutePosition) / plot.AbsoluteSize
		return math.clamp(alpha.X, 0, 1), min + (1 - math.clamp(alpha.Y, 0, 1)) * (max - min)
	end

	local function getAlpha(id: number): Vector2
		local index = findIndex(id)
		if not index then
			return Vector2.zero
		end

		local point = points()[index]
		return Vector2.new(point.Time, 1 - (point.Value - min) / (max - min))
	end

	local function transition(): Motion.Transition
		return if draggingId() ~= 0 then Motion.Follow else Motion.Snappy
	end

	local _, bindGraphDrag = useDrag({
		Enabled = function()
			return not isDisabled()
		end,
		Began = function(position)
			local time, amount = toPoint(position)
			local id = addPoint(time, amount)

			if id then
				selectedId(id)
				draggingId(id)
			end
		end,
		Moved = function(position)
			if draggingId() ~= 0 then
				movePoint(draggingId(), toPoint(position))
			end
		end,
		Ended = function()
			draggingId(0)
			commit()
		end,
	})

	local function Line(id: number)
		local from = useAnimation(
			function()
				return getAlpha(id)
			end,
			transition
		)

		local to = useAnimation(
			function()
				local index = findIndex(id)
				local following = if index then points()[index + 1] else nil

				return if following then getAlpha(following.Id) else getAlpha(id)
			end,
			transition
		)

		local function getDelta(): Vector2
			return (to() - from()) * graphSize()
		end

		return create("Frame")({
			Name = "Line",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = function()
				local middle = (from() + to()) / 2
				return UDim2.fromScale(middle.X, middle.Y)
			end,
			Size = function()
				return UDim2.fromOffset(getDelta().Magnitude, LINE_THICKNESS)
			end,
			Rotation = function()
				local delta = getDelta()
				return math.deg(math.atan2(delta.Y, delta.X))
			end,
			BackgroundColor3 = function()
				return if isDisabled() then palette().TextMuted else palette().Accent
			end,
			BorderSizePixel = 0,
			ZIndex = 2,
		})
	end

	local function PointHandle(id: number)
		local hovering, bindHover = useHover()
		local setCursor = useCursor()

		local position = useAnimation(
			function()
				return getAlpha(id)
			end,
			transition
		)

		local fill = useAnimation(function()
			return if selectedId() == id then palette().Accent else palette().Background
		end)

		local dragging, bindDrag = useDrag({
			Enabled = function()
				return not isDisabled()
			end,
			Began = function()
				selectedId(id)
				draggingId(id)
			end,
			Moved = function(pointer)
				movePoint(id, toPoint(pointer))
			end,
			Ended = function()
				draggingId(0)
				commit()
			end,
		})

		fluid.effect(function()
			setCursor(
				if isDisabled() then nil
					elseif dragging() then Cursor.ClosedHand
					elseif hovering() then Cursor.OpenHand
					else nil,
				dragging()
			)
		end)

		return create("TextButton")({
			Name = "Point",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = function()
				return UDim2.fromScale(position().X, position().Y)
			end,
			Size = UDim2.fromOffset(HIT_SIZE, HIT_SIZE),
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 3,
			MouseButton2Click = function()
				removePoint(id)
			end,
			bindHover,
			bindDrag,
			create("Frame")({
				Name = "Dot",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(POINT_SIZE, POINT_SIZE),
				BackgroundColor3 = fill,
				BorderSizePixel = 0,
				create("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
				create("UIStroke")({
					Thickness = 2,
					Color = function()
						return if isDisabled() then palette().TextMuted else palette().Accent
					end,
				}),
			}),
		})
	end

	local function RemoveButton()
		local hovering, bindHover = useHover()

		local function canRemove(): boolean
			local index = findIndex(selectedId())
			return index ~= nil and index > 1 and index < #points() and not isDisabled()
		end

		local shown = useAnimation(
			function()
				return if canRemove() then 1 else 0
			end,
			Motion.Snappy
		)

		return create("ImageButton")({
			Name = "Remove",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.fromScale(1, 0.5),
			Size = UDim2.fromOffset(16, 16),
			ImageTransparency = function()
				return 1 - shown()
			end,
			BackgroundTransparency = 1,
			Image = Icons.Close,
			ImageColor3 = function()
				return if hovering() then palette().Error else palette().TextMuted
			end,
			Visible = function()
				return shown() > 0.05
			end,
			Activated = function()
				removePoint(selectedId())
			end,
			bindHover,
		})
	end

	local function getSelected(): Point?
		local index = findIndex(selectedId())
		return if index then points()[index] else points()[1]
	end

	local function Field(name: string, order: number, field: "Time" | "Value", low: number, high: number)
		return create("Frame")({
			Name = name,
			Position = UDim2.new((order - 1) * 0.5, -6 * (order - 1), 0, 0),
			Size = UDim2.new(0.5, -18, 1, 0),
			BackgroundTransparency = 1,
			create("TextLabel")({
				Name = "Label",
				Size = UDim2.new(0, LABEL_WIDTH, 1, 0),
				BackgroundTransparency = 1,
				FontFace = Font.fromEnum(Constants.Font),
				Text = name,
				TextSize = Constants.TextSize,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = function()
					return palette().TextMuted
				end,
			}),
			NumericInput(
				{
					Position = UDim2.fromOffset(LABEL_WIDTH, 0),
					Size = UDim2.new(1, -LABEL_WIDTH, 1, 0),
					Min = low,
					Max = high,
					Step = (high - low) / 100,
					Disabled = isDisabled,
					Theme = props.Theme,
					Value = function()
						local point = getSelected()
						return if point then (point :: any)[field] else 0
					end,
					Changed = function(amount: number)
						local point = getSelected()
						if not point then
							return
						end

						movePoint(
							point.Id,
							if field == "Time" then amount else point.Time,
							if field == "Value" then amount else point.Value
						)

						commit()
					end,
				} :: any
			),
		})
	end

	local grid = {}
	for step = 0, GRID_STEPS do
		for _, vertical in { true, false } do
			table.insert(
				grid,
				create("Frame")({
					Name = "Grid",
					Position = if vertical then UDim2.fromScale(step / GRID_STEPS, 0)
						else UDim2.fromScale(0, step / GRID_STEPS),
					Size = if vertical then UDim2.new(0, 1, 1, 0) else UDim2.new(1, 0, 0, 1),
					BackgroundColor3 = function()
						return palette().Border
					end,
					BackgroundTransparency = if step == 0 or step == GRID_STEPS then 0.2 else 0.6,
					BorderSizePixel = 0,
				})
			)
		end
	end

	return create("Frame")({
		layoutProps(props, "NumberSequencePicker", UDim2.new(1, 0, 0, HEIGHT)),
		BackgroundTransparency = 1,
		create("Frame")({
			Name = "Graph",
			Active = true,
			Size = UDim2.new(1, 0, 1, -FOOTER_HEIGHT - Constants.Spacing),
			BackgroundColor3 = function()
				return palette().Background
			end,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			bindGraphDrag,
			corner(),
			create("UIStroke")({
				Color = function()
					return palette().Border
				end,
			}),
			create("Frame")({
				Name = "Plot",
				Position = UDim2.fromOffset(INSET, INSET),
				Size = UDim2.new(1, -INSET * 2, 1, -INSET * 2),
				BackgroundTransparency = 1,
				fluid.changed("AbsoluteSize", graphSize),
				fluid.action(function(instance: Instance)
					plot = instance :: Frame
				end),
				grid,
				fluid.for_values(ids, Line),
				fluid.for_values(ids, PointHandle),
			}),
		}),
		create("Frame")({
			Name = "Footer",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, FOOTER_HEIGHT),
			BackgroundTransparency = 1,
			Field("Time", 1, "Time", 0, 1),
			Field("Value", 2, "Value", min, max),
			RemoveButton(),
		}),
		childrenOf(props),
	})
end

return NumberSequencePicker
