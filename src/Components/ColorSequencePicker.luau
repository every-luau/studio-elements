--[=[
	@class ColorSequencePicker

	Gradient editor for a `ColorSequence`, such as the color of a beam or a
	particle. Click the bar to add a color, drag its marker, even past the others,
	right-click it to remove it. The fields under the bar edit the selected color.

	```luau
	ColorSequencePicker({
		Value = gradient,
		Changed = gradient,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Cursor = require("@config/Cursor")
const Theme = require("@config/Theme")

const useAnimation = require("@hooks/useAnimation")
const useCursor = require("@hooks/useCursor")
const useDrag = require("@hooks/useDrag")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const corner = require("@utils/corner")
const forValues = require("@utils/forValues")
const layoutProps = require("@utils/layoutProps")
const placePoint = require("@utils/placePoint")
const resolveProp = require("@utils/resolveProp")

const ColorPicker = require("@components/ColorPicker")
const IconButton = require("@components/IconButton")
const NumericInput = require("@components/NumericInput")

const create = fluid.create

const BAR_HEIGHT = 24
const MARKER_SIZE = Vector2.new(10, 14)
const MARKER_GAP = 4
const FOOTER_HEIGHT = Constants.ControlHeight
const HEIGHT = BAR_HEIGHT + MARKER_GAP + MARKER_SIZE.Y + Constants.Spacing + FOOTER_HEIGHT
const INSET = MARKER_SIZE.X / 2
const TIME_WIDTH = 72
const MAX_POINTS = 20
const MIN_GAP = 0.001

--[=[
	@interface Props
	@within ColorSequencePicker
	.Value CommonProps.UsedAs<ColorSequence>
	.Disabled CommonProps.UsedAs<boolean>?
	.Changed ((sequence: ColorSequence) -> ())?
	.Committed ((sequence: ColorSequence) -> ())?
	.Theme Theme.Palette?

	The first and last colors stay at the ends and cannot be removed, and a
	sequence holds 20 colors at most, both rules of `ColorSequence` itself.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<ColorSequence>,
	Disabled: CommonProps.UsedAs<boolean>?,
	Changed: ((sequence: ColorSequence) -> ())?,
	Committed: ((sequence: ColorSequence) -> ())?,
	Theme: Theme.Palette?,
}

type Point = { Id: number, Time: number, Color: Color3 }

local function toSequence(points: { Point }): ColorSequence
	local keypoints = {}
	for _, point in points do
		table.insert(keypoints, ColorSequenceKeypoint.new(point.Time, point.Color))
	end

	return ColorSequence.new(keypoints)
end

--[=[
	@within ColorSequencePicker

	@param props ColorSequencePicker.Props
	@return Frame
]=]
local function ColorSequencePicker(props: Props)
	local palette = usePalette(props.Theme)

	local value = resolveProp(props.Value) :: any
	local disabled = resolveProp(props.Disabled)

	local nextId = 0
	local points = fluid.source({} :: { Point })
	local selectedId = fluid.source(0)
	local draggingId = 0
	local track: Frame? = nil

	local function isDisabled(): boolean
		return fluid.read(disabled) == true
	end

	local function createId(): number
		nextId += 1
		return nextId
	end

	fluid.effect(function()
		local sequence: ColorSequence = fluid.read(value)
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
					Color = keypoint.Value,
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

	local function getPoint(id: number): Point
		return points()[findIndex(id) or 1]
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

	local function isEnd(id: number): boolean
		local index = findIndex(id)
		return index == nil or index == 1 or index == #points()
	end

	local function update(id: number, time: number, color: Color3)
		local index = findIndex(id)
		if not index or isDisabled() then
			return
		end

		local nextPoints = table.clone(points())
		local moved = table.clone(nextPoints[index])

		moved.Color = color

		if isEnd(id) then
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

	local function remove(id: number)
		local index = findIndex(id)
		if not index or isEnd(id) or isDisabled() then
			return
		end

		local nextPoints = table.clone(points())
		table.remove(nextPoints, index)
		selectedId(nextPoints[index - 1].Id)
		setPoints(nextPoints)
		commit()
	end

	local function add(time: number): number?
		local current = points()
		if #current >= MAX_POINTS then
			return nil
		end

		for index = 2, #current do
			local before = current[index - 1]
			local after = current[index]

			if time > before.Time + MIN_GAP and time < after.Time - MIN_GAP then
				local id = createId()
				local alpha = (time - before.Time) / (after.Time - before.Time)
				local nextPoints = table.clone(current)

				table.insert(nextPoints, index, { Id = id, Time = time, Color = before.Color:Lerp(after.Color, alpha) })
				setPoints(nextPoints)

				return id
			end
		end

		return nil
	end

	local function toTime(position: Vector2): number
		if not track then
			return 0
		end

		return math.clamp((position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
	end

	local function getSelectedId(): number
		return getPoint(selectedId()).Id
	end

	local hoveringBar, bindBarHover = useHover()
	local setBarCursor = useCursor()

	local draggingBar, bindBarDrag = useDrag({
		Enabled = function()
			return not isDisabled()
		end,
		Began = function(position)
			local id = add(toTime(position))
			draggingId = id or 0

			if id then
				selectedId(id)
			end
		end,
		Moved = function(position)
			if draggingId ~= 0 then
				update(draggingId, toTime(position), getPoint(draggingId).Color)
			end
		end,
		Ended = function()
			draggingId = 0
			commit()
		end,
	})

	fluid.effect(function()
		setBarCursor(if (hoveringBar() or draggingBar()) and not isDisabled() then Cursor.Cross else nil, draggingBar())
	end)

	local function Marker(id: number)
		local hovering, bindHover = useHover()
		local setCursor = useCursor()

		local border = useAnimation(function()
			if getSelectedId() == id and not isDisabled() then
				return palette().Selected
			end

			return if hovering() then palette().Text else palette().TextMuted
		end)

		local dragging, bindDrag = useDrag({
			Enabled = function()
				return not isDisabled()
			end,
			Began = function()
				selectedId(id)
			end,
			Moved = function(position)
				if not isEnd(id) then
					update(id, toTime(position), getPoint(id).Color)
				end
			end,
			Ended = commit,
		})

		fluid.effect(function()
			local cursor = if isEnd(id) then Cursor.PointingHand else Cursor.SizeEW
			setCursor(if (hovering() or dragging()) and not isDisabled() then cursor else nil, dragging())
		end)

		return create("TextButton")({
			Name = "Marker",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = function()
				return UDim2.new(getPoint(id).Time, 0, 0, BAR_HEIGHT + MARKER_GAP)
			end,
			Size = UDim2.fromOffset(MARKER_SIZE.X, MARKER_SIZE.Y),
			BackgroundColor3 = function()
				return getPoint(id).Color
			end,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 2,
			MouseButton2Click = function()
				remove(id)
			end,
			bindHover,
			bindDrag,
			corner(),
			create("UIStroke")({
				Color = border,
				Thickness = 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
		})
	end

	return create("Frame")({
		layoutProps(props, "ColorSequencePicker", UDim2.new(1, 0, 0, HEIGHT)),
		BackgroundTransparency = 1,
		create("Frame")({
			Name = "Bar",
			Active = true,
			Size = UDim2.new(1, 0, 0, BAR_HEIGHT),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			bindBarHover,
			bindBarDrag,
			corner(),
			create("UIGradient")({
				Color = function()
					return toSequence(points())
				end,
			}),
		}),
		create("Frame")({
			Name = "Track",
			Position = UDim2.fromOffset(INSET, 0),
			Size = UDim2.new(1, -INSET * 2, 0, BAR_HEIGHT + MARKER_GAP + MARKER_SIZE.Y),
			BackgroundTransparency = 1,
			fluid.action(function(instance: Instance)
				track = instance :: Frame
			end),
			forValues(ids, Marker),
		}),
		create("Frame")({
			Name = "Footer",
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, FOOTER_HEIGHT),
			BackgroundTransparency = 1,
			NumericInput(
				{
					Name = "Time",
					Size = UDim2.new(0, TIME_WIDTH, 1, 0),
					Min = 0,
					Max = 1,
					Step = 0.01,
					Disabled = function()
						return isDisabled() or isEnd(getSelectedId())
					end,
					Theme = props.Theme,
					Value = function()
						return getPoint(selectedId()).Time
					end,
					Changed = function(time: number)
						local point = getPoint(selectedId())
						update(point.Id, time, point.Color)
						commit()
					end,
				} :: any
			),
			ColorPicker(
				{
					Position = UDim2.fromOffset(TIME_WIDTH + Constants.Spacing, 0),
					Size = UDim2.new(1, -TIME_WIDTH - FOOTER_HEIGHT - Constants.Spacing * 2, 1, 0),
					Disabled = isDisabled,
					Theme = props.Theme,
					Value = function()
						return getPoint(selectedId()).Color
					end,
					Changed = function(color: Color3)
						local point = getPoint(selectedId())
						update(point.Id, point.Time, color)
					end,
					OpenChanged = function(open: boolean)
						if not open then
							commit()
						end
					end,
				} :: any
			),
			IconButton({
				Name = "Remove",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(1, 0),
				Icon = "trash-can",
				Tooltip = "Remove this color",
				Disabled = function()
					return isDisabled() or isEnd(getSelectedId())
				end,
				Theme = props.Theme,
				Activated = function()
					remove(getSelectedId())
				end,
			}),
		}),
		childrenOf(props),
	})
end

return ColorSequencePicker
