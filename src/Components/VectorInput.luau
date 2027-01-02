--[=[
	@class VectorInput

	Editor for a Vector2, a Vector3, a UDim or a UDim2 in one field, which shows each
	axis with its letter and its color, or a line of text when it is too narrow. A
	click on an axis selects its numbers, and a second click selects everything.
	`PropertyGrid` uses it.

	```luau
	local offset = fluid.source(Vector3.new(0, 4, 0))

	VectorInput({ Value = offset, Changed = offset })
	```

	The field is edited as text, written as Studio does: `0, 4, 0` or
	`{1, -16}, {0, 24}`. Each part takes a calculation, such as `0, 16*2, +=5`. On a
	vector, a single number or calculation applies to every axis: `5` or `*=2`. The
	code of a value can be pasted too: `Vector3.new(0, 4, 0)`.

	On a `UDim` or a `UDim2`, a number alone is a scale when it has a decimal point, and an
	offset otherwise: `.5` gives `{0.5, 0}, {0.5, 0}`, `200` gives `{0, 200}, {0, 200}` and
	`1.0, 24` gives `{1, 0}, {0, 24}`.
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Theme = require("@config/Theme")

const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const evaluate = require("@utils/evaluate")
const formatNumber = require("@utils/formatNumber")
const getTextSize = require("@utils/getTextSize")
const numericCodecs = require("@utils/numericCodecs")
const readParts = require("@utils/readParts")
const resolveProp = require("@utils/resolveProp")
const textFocus = require("@utils/textFocus")

const Input = require("@components/Input")
const Label = require("@components/Label")

const create = fluid.create

const DEFAULT_DECIMALS = 3
const AXIS_WIDTH = 13
const AXIS_GAP = 2
const SEPARATOR_GAP = 7
const SEPARATOR_HEIGHT = 12
const MIN_NUMBERS_WIDTH = 20
const CLICK_DISTANCE = 4

const AXIS_COLORS: { [string]: string } = {
	X = "Error",
	Y = "Success",
	Z = "Accent",
}

type Axis = { Name: string, First: number, Last: number }

--[=[
	@interface Props
	@within VectorInput
	.Value CommonProps.UsedAs<numericCodecs.NumericValue>
	.Min number?
	.Max number?
	.Decimals number?
	.Mixed ((index: number) -> boolean)?
	.Leading any
	.Trailing any
	.Bare boolean?
	.Disabled CommonProps.UsedAs<boolean>?
	.Changed ((value: any) -> ())?
	.PartsChanged ((change: (parts: { number }) -> { number }) -> ())?
	.Ref ((box: TextBox) -> ())?
	.Theme Theme.Palette?

	The kind of value is read when the component is built and must not change
	afterwards. `Decimals` defaults to 3.

	To edit several values at once, `Mixed` tells which parts differ. They show a
	dash, and a dash that stays leaves the part of each value as it is. Then
	`PartsChanged` replaces `Changed`: apply its `change` to the parts of each value.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<numericCodecs.NumericValue>,
	Min: number?,
	Max: number?,
	Decimals: number?,
	Mixed: ((index: number) -> boolean)?,
	Leading: any,
	Trailing: any,
	Bare: boolean?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Changed: ((value: any) -> ())?,
	PartsChanged: ((change: (parts: { number }) -> { number }) -> ())?,
	Ref: ((box: TextBox) -> ())?,
	Theme: Theme.Palette?,
}

local function getAxes(labels: { string }): { Axis }
	local axes: { Axis } = {}
	for index, label in labels do
		if label ~= "" then
			table.insert(axes, { Name = label, First = index, Last = index })
		elseif #axes > 0 then
			axes[#axes].Last = index
		end
	end

	return axes
end

--[=[
	@within VectorInput

	@param props VectorInput.Props
	@return Frame
]=]
local function VectorInput(props: Props)
	local palette = usePalette(props.Theme)
	local value = resolveProp(props.Value) :: any
	local disabled = resolveProp(props.Disabled)
	local decimals = props.Decimals or DEFAULT_DECIMALS

	local kind = typeof(
		fluid.untrack(function()
			return fluid.read(value)
		end)
	)

	local codec = numericCodecs[kind] or error(`VectorInput cannot edit a {kind}`, 2)
	local axes = getAxes(codec.Labels)
	local available = fluid.source(0)
	local textBox: TextBox? = nil
	local clicked: Axis? = nil
	local isAxisSelected = false
	local pressedAt: Vector3? = nil

	local function isDisabled(): boolean
		return fluid.read(disabled) == true
	end

	local function getTexts(): { string }
		local texts: { string } = {}
		for index, part in codec.Unpack(fluid.read(value)) do
			local isMixed = props.Mixed ~= nil and props.Mixed(index)
			texts[index] = if isMixed then Constants.MixedText else formatNumber(part, decimals)
		end

		return texts
	end

	local function getText(): string
		return string.format(codec.Format, table.unpack(getTexts()))
	end

	local function apply(pieces: { string }, parts: { number }): { number }?
		local texts = getTexts()
		local nextParts: { number } = {}

		for index, piece in pieces do
			if piece == texts[index] or piece == Constants.MixedText then
				nextParts[index] = parts[index]
				continue
			end

			local result = evaluate(piece, parts[index])
			if not result then
				return nil
			end

			local power = if codec.Whole[index] then 1 else 10 ^ decimals
			nextParts[index] = math.clamp(
				math.round(result * power) / power,
				props.Min or -math.huge,
				props.Max or math.huge
			)
		end

		return nextParts
	end

	local function selectAxis(box: TextBox, axis: Axis)
		local first, last = 1, 0
		for index, text in getTexts() do
			local start, stop = string.find(box.Text, text, last + 1, true)
			if not start or not stop then
				return
			end

			if index == axis.First then
				first = start
			end

			last = stop

			if index == axis.Last then
				break
			end
		end

		box.SelectionStart = first
		box.CursorPosition = last + 1
		isAxisSelected = true
	end

	local function onPressed(box: TextBox, input: InputObject)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end

		pressedAt = if isAxisSelected and textFocus.wasFocused(box) then input.Position else nil
		isAxisSelected = false
	end

	local function onReleased(box: TextBox, input: InputObject)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 or not pressedAt then
			return
		end

		local distance = (input.Position - pressedAt).Magnitude
		pressedAt = nil

		if distance <= CLICK_DISTANCE then
			task.defer(textFocus.selectAll)
		end
	end

	local function getNumbers(axis: Axis): string
		return table.concat(getTexts(), ", ", axis.First, axis.Last)
	end

	local function getInset(index: number): number
		return if index > 1 then SEPARATOR_GAP else 0
	end

	local layout = fluid.derive(function()
		local widths: { number } = {}
		local total, fixed = 0, 0

		for index, axis in axes do
			local width = math.ceil(getTextSize(getNumbers(axis)).X) + 1
			widths[index] = math.max(width, MIN_NUMBERS_WIDTH)
			total += widths[index]
			fixed += getInset(index) + AXIS_WIDTH + AXIS_GAP
		end

		return { Widths = widths, Total = total, Fixed = fixed }
	end)

	local function showsAxes(): boolean
		return #axes > 0 and available() >= layout().Total + layout().Fixed
	end

	local function getWidth(index: number): number
		local current = layout()
		local free = math.max(available() - current.Fixed, 0)
		return getInset(index) + AXIS_WIDTH + AXIS_GAP + free * current.Widths[index] / current.Total
	end

	local function getLeft(index: number): number
		local left = 0
		for other = 1, index - 1 do
			left += getWidth(other)
		end

		return left
	end

	local function AxisView(axis: Axis, index: number)
		local inset = getInset(index)

		return create("TextButton")({
			Name = axis.Name,
			Position = function()
				return UDim2.fromOffset(math.round(getLeft(index)), 0)
			end,
			Size = function()
				return UDim2.new(0, math.round(getWidth(index)), 1, 0)
			end,
			BackgroundTransparency = 1,
			Text = "",
			Active = function()
				return not isDisabled()
			end,
			Activated = function()
				if textBox and not isDisabled() then
					clicked = axis
					textBox:CaptureFocus()
				end
			end,
			if index > 1 then create("Frame")({
					Name = "Separator",
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.fromScale(0, 0.5),
					Size = UDim2.fromOffset(1, SEPARATOR_HEIGHT),
					BackgroundColor3 = function()
						return palette().Border
					end,
					BorderSizePixel = 0,
				})
				else nil,
			Label({
				Name = "Axis",
				AutomaticSize = Enum.AutomaticSize.None,
				Position = UDim2.fromOffset(inset, 0),
				Size = UDim2.new(0, AXIS_WIDTH, 1, 0),
				Text = axis.Name,
				TextSize = Constants.TextSize - 1,
				TextColor = function()
					return if isDisabled() then palette().TextMuted else (palette() :: any)[AXIS_COLORS[axis.Name]]
				end,
				TextXAlignment = Enum.TextXAlignment.Left,
				Theme = props.Theme,
			}),
			Label({
				Name = "Numbers",
				AutomaticSize = Enum.AutomaticSize.None,
				Position = UDim2.fromOffset(inset + AXIS_WIDTH, 0),
				Size = UDim2.new(1, -inset - AXIS_WIDTH - AXIS_GAP, 1, 0),
				Text = function()
					return getNumbers(axis)
				end,
				TextColor = function()
					return if isDisabled() then palette().TextMuted else palette().Text
				end,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = Enum.TextXAlignment.Left,
				Theme = props.Theme,
			}),
		})
	end

	local axisViews = {}
	for index, axis in axes do
		table.insert(axisViews, AxisView(axis, index))
	end

	return Input(
		{
			Name = props.Name or "VectorInput",
			Size = props.Size,
			Position = props.Position,
			AnchorPoint = props.AnchorPoint,
			LayoutOrder = props.LayoutOrder,
			Visible = props.Visible,
			ZIndex = props.ZIndex,
			Leading = props.Leading,
			Trailing = props.Trailing,
			Bare = props.Bare,
			Disabled = props.Disabled,
			SelectOnFocus = true,
			Display = axisViews,
			DisplayShown = showsAxes,
			Value = getText,
			Validate = function(text: string)
				local pieces = readParts(text, kind, Constants.MixedText)
				return pieces ~= nil and apply(pieces, codec.Unpack(fluid.read(value))) ~= nil
			end,
			Committed = function(text: string)
				local pieces = readParts(text, kind, Constants.MixedText)
				if text == getText() or not pieces then
					return
				end

				if props.PartsChanged then
					props.PartsChanged(function(parts)
						return apply(pieces, parts) or parts
					end)
				elseif props.Changed then
					local parts = codec.Unpack(fluid.read(value))
					props.Changed(codec.Pack(apply(pieces, parts) or parts))
				end
			end,
			FocusChanged = function(focused: boolean)
				isAxisSelected = false

				if focused and clicked and textBox then
					selectAxis(textBox, clicked)
				end

				clicked = nil
			end,
			Ref = function(box: TextBox)
				textBox = box
				available(box.AbsoluteSize.X)

				fluid.cleanup(
					box:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
						available(box.AbsoluteSize.X)
					end)
				)

				fluid.cleanup(
					box:GetPropertyChangedSignal("Text"):Connect(function()
						isAxisSelected = false
					end)
				)

				fluid.cleanup(
					box.InputBegan:Connect(function(input: InputObject)
						onPressed(box, input)
					end)
				)

				fluid.cleanup(
					box.InputEnded:Connect(function(input: InputObject)
						onReleased(box, input)
					end)
				)

				if props.Ref then
					props.Ref(box)
				end
			end,
			Theme = props.Theme,
			childrenOf(props),
		} :: any
	)
end

return VectorInput
