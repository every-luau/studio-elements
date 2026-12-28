--[=[
	@class NumericInput

	Number editor. It takes a number, a Vector2, a Vector3, a UDim or a UDim2 and
	shows one field per component. Type a value, or drag a field's axis
	sideways to scrub it. For a vector on a single line, see `VectorInput`. A field also takes a calculation, such as `16*2`, or a
	change of its value, such as `+=5`.

	```luau
	local position = fluid.source(Vector3.new(0, 5, 0))

	NumericInput({
		Value = position,
		Step = 0.5,
		Changed = position,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Cursor = require("@config/Cursor")
const Motion = require("@config/Motion")
const Theme = require("@config/Theme")

const useAnimation = require("@hooks/useAnimation")
const useCursor = require("@hooks/useCursor")
const useDrag = require("@hooks/useDrag")
const useFrame = require("@hooks/useFrame")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")
const usePress = require("@hooks/usePress")
const childrenOf = require("@utils/childrenOf")
const corner = require("@utils/corner")
const evaluate = require("@utils/evaluate")
const formatNumber = require("@utils/formatNumber")
const layoutProps = require("@utils/layoutProps")
const numericCodecs = require("@utils/numericCodecs")
const resolveProp = require("@utils/resolveProp")

const Icon = require("@components/Icon")
const Input = require("@components/Input")
const Label = require("@components/Label")

const create = fluid.create

const PIXELS_PER_STEP = 4
const AXIS_WIDTH = 12
const STEPPER_WIDTH = 16
const STEPPER_INSET = 2
const STEPPER_RADIUS = 2
const STEPPER_ICON_SIZE = 12
const FIELD_PADDING = 8
const LIMIT_TRANSPARENCY = 0.6
const REPEAT_DELAY = 0.4
const REPEAT_INTERVAL = 0.05
const FIELD_GAP = 4
const SHIFT_FACTOR = 10

export type NumericValue = numericCodecs.NumericValue

--[=[
	@interface Props
	@within NumericInput
	.Value CommonProps.UsedAs<NumericValue>
	.Min number?
	.Max number?
	.Step number?
	.Decimals number?
	.Bare boolean?
	.Mixed ((index: number) -> boolean)?
	.Disabled CommonProps.UsedAs<boolean>?
	.Changed ((value: any) -> ())?
	.PartChanged ((index: number, change: (current: number) -> number) -> ())?
	.FocusChanged ((focused: boolean) -> ())?
	.Ref ((box: TextBox) -> ())?
	.Theme Theme.Palette?

	`Step` (defaults to 1) is what an arrow click and 4 pixels of scrubbing add;
	holding Shift as you press makes it ten times bigger. Keep an arrow pressed to
	repeat it; it fades once the value reaches `Min` or `Max`. `Decimals`
	(defaults to 3) rounds what is shown and stored. The offsets of a UDim are
	always whole.

	The kind of value is read when the component is built and must not change
	afterwards. `Changed` gets a value of that same kind.

	To edit several values at once, `Mixed` tells which fields show a dash, and
	`PartChanged` replaces `Changed`: apply its `change` to that part of each
	value, so that `+=5` or an arrow moves each one from where it is.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<NumericValue>,
	Min: number?,
	Max: number?,
	Step: number?,
	Decimals: number?,
	Bare: boolean?,
	Mixed: ((index: number) -> boolean)?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Changed: ((value: any) -> ())?,
	PartChanged: ((index: number, change: (current: number) -> number) -> ())?,
	FocusChanged: ((focused: boolean) -> ())?,
	Ref: ((box: TextBox) -> ())?,
	Theme: Theme.Palette?,
}

local function round(value: number, decimals: number): number
	local power = 10 ^ decimals
	return math.round(value * power) / power
end

--[=[
	@within NumericInput

	@param props NumericInput.Props
	@return Frame
]=]
local function NumericInput(props: Props)
	local palette = usePalette(props.Theme)

	local value = resolveProp(props.Value) :: any
	local disabled = resolveProp(props.Disabled)

	local kind = typeof(
		fluid.untrack(function()
			return fluid.read(value)
		end)
	)

	local codec = numericCodecs[kind] or error(`NumericInput cannot edit a {kind}`, 2)
	local count = #codec.Labels
	local step = props.Step or 1
	local decimals = props.Decimals or 3

	local function isDisabled(): boolean
		return fluid.read(disabled) == true
	end

	local function isMixed(index: number): boolean
		return props.Mixed ~= nil and props.Mixed(index)
	end

	local function getPart(index: number): number
		return codec.Unpack(fluid.read(value))[index]
	end

	local function getText(index: number): string
		return if isMixed(index) then "" else formatNumber(getPart(index), decimals)
	end

	local function changePart(index: number, change: (current: number) -> number)
		if isDisabled() then
			return
		end

		local places = if codec.Whole[index] then 0 else decimals

		local function apply(current: number): number
			return math.clamp(round(change(current), places), props.Min or -math.huge, props.Max or math.huge)
		end

		local parts = codec.Unpack(fluid.read(value))
		local nextPart = apply(parts[index])

		if parts[index] == nextPart and not isMixed(index) then
			return
		end

		if props.PartChanged then
			props.PartChanged(index, apply)
		elseif props.Changed then
			parts[index] = nextPart
			props.Changed(codec.Pack(parts))
		end
	end

	local function addToPart(index: number, amount: number)
		changePart(
			index,
			function(current)
				return current + amount
			end
		)
	end

	local function getStep(index: number, input: InputObject): number
		local base = if codec.Whole[index] then math.max(math.round(step), 1) else step
		return if input:IsModifierKeyDown(Enum.ModifierKey.Shift) then base * SHIFT_FACTOR else base
	end

	local function ScrubLabel(index: number)
		local hovering, bindHover = useHover()
		local setCursor = useCursor()
		local startX = 0
		local startValue = 0
		local movedSteps = 0
		local relative = false
		local dragStep = step

		local dragging, bindDrag = useDrag({
			Enabled = function()
				return not isDisabled()
			end,
			Began = function(position, input)
				dragStep = getStep(index, input)
				startX = position.X
				startValue = getPart(index)
				movedSteps = 0
				relative = isMixed(index)
			end,
			Moved = function(position)
				local steps = math.round((position.X - startX) / PIXELS_PER_STEP)
				if steps == movedSteps then
					return
				end

				changePart(
					index,
					function(current)
						return if relative then current + (steps - movedSteps) * dragStep
							else startValue + steps * dragStep
					end
				)

				movedSteps = steps
			end,
		})

		local color = useAnimation(function()
			return if (hovering() or dragging()) and not isDisabled() then palette().Text else palette().TextMuted
		end)

		fluid.effect(function()
			setCursor(
				if not (hovering() or dragging()) then nil elseif isDisabled() then Cursor.Forbidden else Cursor.SizeEW,
				dragging()
			)
		end)

		return create("Frame")({
			Name = "Scrub",
			LayoutOrder = 1,
			Active = true,
			Size = UDim2.new(0, AXIS_WIDTH, 1, 0),
			BackgroundTransparency = 1,
			bindHover,
			bindDrag,
			Label({
				Name = "Axis",
				AutomaticSize = Enum.AutomaticSize.None,
				Size = UDim2.fromScale(1, 1),
				Text = codec.Labels[index],
				TextColor = color,
				TextSize = Constants.TextSize - 1,
				TextXAlignment = Enum.TextXAlignment.Left,
				Theme = props.Theme,
			}),
		})
	end

	local function Stepper(index: number, direction: number, shown: () -> number)
		local hovering, bindHover = useHover()
		local pressed, bindPress = usePress()
		local setCursor = useCursor()
		local amount = 0
		local untilRepeat = 0

		local function atLimit(): boolean
			local limit = if direction > 0 then props.Max else props.Min
			return limit ~= nil and not isMixed(index) and (getPart(index) - limit) * direction >= 0
		end

		local function isActive(): boolean
			return hovering() and not isDisabled() and not atLimit()
		end

		local color = useAnimation(function()
			return if isActive() then palette().Text else palette().TextMuted
		end)

		local fill = useAnimation(function()
			return if pressed() then palette().Accent else palette().SurfacePressed
		end)

		local fillShown = useAnimation(function()
			return if isActive() then 1 else 0
		end)

		local arrowShown = useAnimation(function()
			return if atLimit() then 1 - LIMIT_TRANSPARENCY else 1
		end)

		fluid.effect(function()
			setCursor(if isActive() then Cursor.PointingHand else nil)
		end)

		useFrame(
			pressed,
			function(deltaTime)
				if not hovering() then
					return
				end

				untilRepeat -= deltaTime

				if untilRepeat <= 0 then
					untilRepeat = REPEAT_INTERVAL
					addToPart(index, amount)
				end
			end
		)

		return create("TextButton")({
			Name = if direction > 0 then "Up" else "Down",
			Position = UDim2.fromScale(0, if direction > 0 then 0 else 0.5),
			Size = UDim2.fromScale(1, 0.5),
			BackgroundColor3 = fill,
			BackgroundTransparency = function()
				return 1 - fillShown() * shown()
			end,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			fluid.action(function(instance: Instance)
				instance:SetAttribute(Constants.KeepsPress, true)
			end),
			InputBegan = function(input: InputObject)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					amount = direction * getStep(index, input)
					untilRepeat = REPEAT_DELAY
					addToPart(index, amount)
				end
			end,
			bindHover,
			bindPress,
			corner(STEPPER_RADIUS),
			Icon({
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Icon = if direction > 0 then "chevron-small-up" else "chevron-small-down",
				IconSize = STEPPER_ICON_SIZE,
				Color = color,
				Transparency = function()
					return 1 - arrowShown() * shown()
				end,
				Theme = props.Theme,
			}),
		})
	end

	local function Steppers(index: number, shown: () -> number)
		return create("Frame")({
			Name = "Steppers",
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -STEPPER_INSET, 0.5, 0),
			Size = UDim2.new(0, STEPPER_WIDTH, 1, -STEPPER_INSET * 2),
			BackgroundTransparency = 1,
			Stepper(index, 1, shown),
			Stepper(index, -1, shown),
		})
	end

	local function Field(index: number)
		local hovering, bindHover = useHover()
		local focused = fluid.source(false)

		local steppersShown = useAnimation(
			function()
				return if (hovering() or focused()) and not isDisabled() then 1 else 0
			end,
			Motion.Fast
		)

		local reserved = STEPPER_WIDTH + STEPPER_INSET - (if props.Bare then 0 else FIELD_PADDING)
		return Input({
			Name = `Field{index}`,
			LayoutOrder = index,
			Size = UDim2.new(1 / count, -math.ceil(FIELD_GAP * (count - 1) / count), 1, 0),
			Bare = props.Bare,
			Disabled = isDisabled,
			SelectOnFocus = true,
			Ref = if index == 1 then props.Ref else nil,
			Theme = props.Theme,
			Value = function()
				return getText(index)
			end,
			Placeholder = Constants.MixedText,
			Validate = function(text)
				return evaluate(text, getPart(index)) ~= nil
			end,
			Committed = function(text)
				if text == getText(index) then
					return
				end

				changePart(
					index,
					function(current)
						return evaluate(text, current) or current
					end
				)
			end,
			FocusChanged = function(isFocused)
				focused(isFocused)

				if props.FocusChanged then
					props.FocusChanged(isFocused)
				end
			end,
			Leading = if codec.Labels[index] ~= "" then ScrubLabel(index) else nil,
			Trailing = if count == 1 then create("Frame")({
					Name = "SteppersSpace",
					LayoutOrder = 3,
					Size = UDim2.new(0, reserved, 1, 0),
					BackgroundTransparency = 1,
				})
				else nil,
			bindHover,
			if count == 1 then Steppers(index, steppersShown) else nil,
		})
	end

	local fields = {}
	for index in codec.Labels do
		table.insert(fields, Field(index))
	end

	return create("Frame")({
		layoutProps(props, "NumericInput", UDim2.new(1, 0, 0, Constants.ControlHeight)),
		BackgroundTransparency = 1,
		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Horizontal,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, FIELD_GAP),
		}),
		fields,
		childrenOf(props),
	})
end

return NumericInput
