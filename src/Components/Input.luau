--[=[
	@class Input

	Themed text box: a recessed cell whose border lights up while you type.
	Controlled: `Value` is the text shown, and `Changed` is called on every
	keystroke.

	```luau
	local name = fluid.source("")

	Input({
		Value = name,
		Icon = "magnifying-glass",
		Placeholder = "Search anything here...",
		Changed = name,
	})
	```
]=]

const UserInputService = game:GetService("UserInputService")

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Cursor = require("@config/Cursor")
const Icons = require("@config/Icons")
const Motion = require("@config/Motion")
const Theme = require("@config/Theme")

const useAnimation = require("@hooks/useAnimation")
const useCursor = require("@hooks/useCursor")
const useFieldStyle = require("@hooks/useFieldStyle")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")
const useTabStop = require("@hooks/useTabStop")
const childrenOf = require("@utils/childrenOf")
const corner = require("@utils/corner")
const getTypedKey = require("@utils/getTypedKey")
const layoutProps = require("@utils/layoutProps")
const resolveIcon = require("@utils/resolveIcon")
const resolveProp = require("@utils/resolveProp")
const tabStops = require("@utils/tabStops")
const textFocus = require("@utils/textFocus")

const Icon = require("@components/Icon")
const Label = require("@components/Label")

const create = fluid.create

const ICON_SIZE = 12
const CLEAR_SIZE = 14
const PADDING = 8
const GAP = 7
const LEADING_GAP = 4
const PLACEHOLDER_SLIDE = 10
const TAB = "\t"
const LINE = "\n"
const CLICK_TIME = 0.25
const DOUBLE_CLICK = 0.35
const REPLACE_TIME = 0.1

--[=[
	@interface Props
	@within Input
	.Value CommonProps.UsedAs<string>?
	.Placeholder CommonProps.UsedAs<string>?
	.Icon CommonProps.UsedAs<resolveIcon.IconLike>?
	.Leading any
	.Trailing any
	.Display any
	.DisplayShown CommonProps.UsedAs<boolean>?
	.Clearable boolean?
	.Mono boolean?
	.Bare boolean?
	.Disabled CommonProps.UsedAs<boolean>?
	.Invalid CommonProps.UsedAs<boolean>?
	.TextXAlignment Enum.TextXAlignment?
	.SelectOnFocus boolean?
	.Validate ((text: string) -> boolean)?
	.Changed ((text: string) -> ())?
	.Arrows ((direction: number) -> ())?
	.Tabbed ((direction: number) -> ())?
	.Committed ((text: string, enterPressed: boolean) -> ())?
	.FocusChanged ((focused: boolean) -> ())?
	.Ref ((box: TextBox) -> ())?
	.Theme Theme.Palette?

	`Committed` is called when the box loses the focus, unless Escape took it away. If `Validate` refuses the
	text at that point, the field goes back to `Value` and `Committed` is
	not called. `Invalid` keeps the border red.

	The icon goes away while you type, and the text slides into its place.

	`Bare` drops the fill and the border, for a box sitting in the value cell of
	a `Property`. `Leading` and `Trailing` are instances placed on either side of
	the text. `Display` replaces the text while nobody types in the box, unless
	`DisplayShown` is false. `Ref` hands over the TextBox, to focus it from elsewhere.

	`Arrows` is called with -1 for the up arrow and 1 for the down arrow while you type.
	Studio does not send these keys, so the TextBox then has an empty line above and below
	the text, and the arrows are read from where the caret goes: its `Text` has a line
	break on each side. The engine moves the caret before it writes a letter, so a move is
	an arrow only when the text is still the same just after.

	A double click selects all the text. Ctrl + A does it too, but the engine reads it from the
	place of the key on a QWERTY keyboard: on an AZERTY one it is Ctrl + Q, and nothing tells
	the plugin that Ctrl + A was pressed.

	`Tabbed` gets 1 for Tab and -1 for Shift + Tab, which then stay in the box instead of
	going to the next field.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<string>?,
	Placeholder: CommonProps.UsedAs<string>?,
	Icon: CommonProps.UsedAs<resolveIcon.IconLike>?,
	Leading: any,
	Trailing: any,
	Display: any,
	DisplayShown: CommonProps.UsedAs<boolean>?,
	Clearable: boolean?,
	Mono: boolean?,
	Bare: boolean?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Invalid: CommonProps.UsedAs<boolean>?,
	TextXAlignment: Enum.TextXAlignment?,
	SelectOnFocus: boolean?,
	Validate: ((text: string) -> boolean)?,
	Changed: ((text: string) -> ())?,
	Arrows: ((direction: number) -> ())?,
	Tabbed: ((direction: number) -> ())?,
	Committed: ((text: string, enterPressed: boolean) -> ())?,
	FocusChanged: ((focused: boolean) -> ())?,
	Ref: ((box: TextBox) -> ())?,
	Theme: Theme.Palette?,
}

local function wrap(content: string): string
	return LINE .. content .. LINE
end

local function unwrap(raw: string): string
	local content = string.gsub(string.gsub(raw, "^\n", ""), "\n$", "")
	return (string.gsub(content, "[\r\n]+", " "))
end

local function isEnter(raw: string, before: string, range: NumberRange?): boolean
	if range then
		return raw == string.sub(before, 1, range.Min - 1) .. LINE .. string.sub(before, range.Max)
	end

	local _, lines = string.gsub(raw, LINE, "")
	return lines == 3 and #raw == #before + 1
end

--[=[
	@within Input

	@param props Input.Props
	@return Frame
]=]
local function Input(props: Props)
	local palette = usePalette(props.Theme)

	local value = resolveProp(props.Value)
	local placeholder = resolveProp(props.Placeholder)
	local icon = resolveProp(props.Icon)
	local disabled = resolveProp(props.Disabled)
	local invalid = resolveProp(props.Invalid)
	local displayShown = resolveProp(props.DisplayShown)

	local hovering, bindHover = useHover()
	local setCursor = useCursor()
	local focused = fluid.source(false)
	local text = fluid.source("")
	local textBox: TextBox? = nil

	local seen = ""
	local caret = 0
	local isWriting = false
	local isSettling = false
	local pressedAt = 0
	local range: NumberRange? = nil
	local rangeEndedAt: number? = nil

	local function isDisabled(): boolean
		return fluid.read(disabled) == true
	end

	local function hasIcon(): boolean
		return (fluid.read(icon) or "") ~= ""
	end

	local function showsDisplay(): boolean
		return props.Display ~= nil and not focused() and fluid.read(displayShown) ~= false
	end

	local function currentValue(): string
		return fluid.read(value) or ""
	end

	local function getText(box: TextBox): string
		return if props.Arrows then unwrap(box.Text) else box.Text
	end

	local function setText(box: TextBox, nextText: string)
		local raw = if props.Arrows then wrap(nextText) else nextText
		seen = raw
		box.Text = raw
	end

	local function tidy(box: TextBox): boolean
		local raw = box.Text
		local tidied = wrap(unwrap(raw))

		isWriting = true
		task.defer(function()
			isWriting = false
		end)

		if raw == seen then
			return false
		end

		local isRecent = rangeEndedAt == nil or os.clock() - rangeEndedAt < REPLACE_TIME
		local replaced = if isRecent then range else nil
		range = nil

		if box:IsFocused() and isEnter(raw, seen, replaced) then
			box.Text = seen
			box:ReleaseFocus(true)

			return true
		end

		if raw == tidied then
			seen = raw
			return false
		end

		local position = box.CursorPosition + (if string.sub(raw, 1, 1) == LINE then 0 else 1)
		box.Text = tidied

		if box:IsFocused() then
			box.CursorPosition = math.clamp(position, 2, math.max(#tidied, 2))
		end

		return true
	end

	local function followSelection(box: TextBox)
		local start, finish = box.SelectionStart, box.CursorPosition

		if props.Arrows and start > 0 and finish > 0 and start ~= finish then
			local last = math.max(#box.Text, 2)
			local keptStart, keptFinish = math.clamp(start, 2, last), math.clamp(finish, 2, last)

			if keptStart ~= start or keptFinish ~= finish then
				start, finish = keptStart, keptFinish
				box.SelectionStart = start
				box.CursorPosition = finish
			end
		end

		if start > 0 and finish > 0 and start ~= finish then
			range = NumberRange.new(math.min(start, finish), math.max(start, finish))
			rangeEndedAt = nil
		elseif range and not rangeEndedAt then
			rangeEndedAt = os.clock()
		end
	end

	local function onCaretMoved(box: TextBox)
		local position = box.CursorPosition
		if not props.Arrows or not box:IsFocused() or position < 1 or box.SelectionStart > 0 then
			return
		end

		if position >= 2 and position <= #box.Text then
			caret = position
			return
		end

		if isSettling then
			return
		end

		local before = box.Text
		local canBeArrow = focused() and not isWriting and os.clock() - pressedAt > CLICK_TIME
		isSettling = true

		task.defer(function()
			isSettling = false

			if not box:IsFocused() or box.SelectionStart > 0 then
				return
			end

			local isArrow = canBeArrow and box.Text == before
			local goal = math.clamp(if isArrow then caret else box.CursorPosition, 2, math.max(#box.Text, 2))

			caret = goal
			box.CursorPosition = goal

			if isArrow then
				props.Arrows(if position < 2 then -1 else 1)
			end
		end)
	end

	local style = useFieldStyle(
		palette,
		{
			Hovering = hovering,
			Focused = focused,
			Disabled = isDisabled,
			Invalid = function()
				return fluid.read(invalid) == true
			end,
			Bare = function()
				return props.Bare == true
			end,
		}
	)

	local iconShown = useAnimation(
		function()
			return if focused() then 0 else 1
		end,
		Motion.Snappy
	)

	local placeholderShown = useAnimation(
		function()
			return if text() == "" then 1 else 0
		end,
		Motion.Snappy
	)

	local clearShown = useAnimation(
		function()
			return if props.Clearable and text() ~= "" and not isDisabled() then 1 else 0
		end,
		Motion.Snappy
	)

	fluid.effect(function()
		setCursor(if not hovering() then nil elseif isDisabled() then Cursor.Forbidden else Cursor.IBeam)
	end)

	local bindBox = fluid.action(function(instance: Instance)
		local box = instance :: TextBox
		textBox = box

		fluid.effect(function()
			local nextText = currentValue()
			local isKept = not props.Changed and textFocus.isDirty(box)

			if getText(box) ~= nextText and not isKept then
				setText(box, nextText)
			end
		end)

		fluid.cleanup(
			box:GetPropertyChangedSignal("Text"):Connect(function()
				local before = textFocus.getText(box)

				if box:IsFocused() and string.find(box.Text, TAB, 1, true) and #box.Text <= #before + 1 then
					box.Text = before

					if props.Arrows then
						box.CursorPosition = math.clamp(caret - 1, 2, math.max(#before, 2))
					end

					local direction = if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then -1 else 1
					if props.Tabbed then
						props.Tabbed(direction)
					else
						tabStops.leave(box, direction)
					end

					return
				end

				if props.Arrows and tidy(box) then
					return
				end

				local typed = getText(box)
				text(typed)
				textFocus.record(box)

				if props.Changed and box:IsFocused() and typed ~= currentValue() then
					props.Changed(typed)
				end
			end)
		)

		fluid.cleanup(
			box:GetPropertyChangedSignal("CursorPosition"):Connect(function()
				followSelection(box)
				onCaretMoved(box)
			end)
		)

		fluid.cleanup(
			box:GetPropertyChangedSignal("SelectionStart"):Connect(function()
				followSelection(box)
			end)
		)

		fluid.cleanup(
			box.InputBegan:Connect(function(input: InputObject)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					if os.clock() - pressedAt < DOUBLE_CLICK then
						task.defer(textFocus.selectAll)
					end

					pressedAt = os.clock()
				end
			end)
		)

		fluid.cleanup(
			box.Focused:Connect(function()
				focused(true)
				textFocus.set(box, true)

				if props.SelectOnFocus then
					textFocus.selectAll()
				end

				if props.FocusChanged then
					props.FocusChanged(true)
				end
			end)
		)

		fluid.cleanup(
			box.FocusLost:Connect(function(enterPressed: boolean, cause: InputObject?)
				focused(false)
				textFocus.set(box, false)

				local cancelled = cause ~= nil and cause.KeyCode == Enum.KeyCode.Escape
				if props.Committed and not cancelled and (not props.Validate or props.Validate(getText(box))) then
					props.Committed(getText(box), enterPressed)
				end

				if value ~= nil then
					setText(box, currentValue())
				end

				if props.FocusChanged then
					props.FocusChanged(false)
				end
			end)
		)

		text(currentValue())

		if props.Arrows then
			textFocus.setWrapped(box)
			setText(box, currentValue())
		end

		if props.Ref then
			props.Ref(box)
		end
	end)

	local function clear()
		local box = textBox
		if not box or isDisabled() then
			return
		end

		setText(box, "")

		if props.Changed then
			props.Changed("")
		end

		box:CaptureFocus()
	end

	local function open(typed: string?)
		if textBox and not isDisabled() then
			textFocus.open(textBox, typed)
		end
	end

	local bindTab = useTabStop({
		Activated = open,
		IsQuiet = focused,
		IsEnabled = function()
			return not isDisabled()
		end,
		Focus = function(isTyping)
			if isTyping then
				open()
			end
		end,
		Keys = function(key, input)
			local typed = getTypedKey(key, input:IsModifierKeyDown(Enum.ModifierKey.Shift))
			if typed then
				open(typed)
			end

			return typed ~= nil
		end,
	})

	local font = Font.fromEnum(if props.Mono then Constants.MonoFont else Constants.Font)
	local inset = if props.Bare then 0 else PADDING
	local gap = if props.Leading then LEADING_GAP else GAP
	local alignment = props.TextXAlignment or Enum.TextXAlignment.Left

	return create("Frame")({
		layoutProps(props, "Input", UDim2.new(1, 0, 0, Constants.ControlHeight)),
		BackgroundColor3 = style.Fill,
		BackgroundTransparency = style.FillTransparency,
		BorderSizePixel = 0,
		bindHover,
		bindTab,
		corner(),
		create("UIStroke")({
			Color = style.Border,
			Transparency = style.BorderTransparency,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		create("Frame")({
			Name = "Row",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			create("UIPadding")({
				PaddingLeft = function()
					return UDim.new(0, if hasIcon() then inset - gap * (1 - iconShown()) else inset)
				end,
				PaddingRight = UDim.new(0, inset),
			}),
			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Horizontal,
				SortOrder = Enum.SortOrder.LayoutOrder,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, gap),
			}),
			create("Frame")({
				Name = "IconSlot",
				LayoutOrder = 1,
				Size = function()
					return UDim2.fromOffset(ICON_SIZE * iconShown(), ICON_SIZE)
				end,
				BackgroundTransparency = 1,
				Visible = hasIcon,
				Icon({
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.fromScale(1, 0),
					Icon = props.Icon,
					IconSize = ICON_SIZE,
					Color = "Muted",
					Transparency = function()
						return 1 - iconShown()
					end,
					Theme = props.Theme,
				}),
			}),
			props.Leading,
			create("Frame")({
				Name = "TextArea",
				LayoutOrder = 2,
				Size = UDim2.fromScale(0, 1),
				BackgroundTransparency = 1,
				ClipsDescendants = true,
				create("UIFlexItem")({ FlexMode = Enum.UIFlexMode.Fill }),
				Label({
					Name = "Placeholder",
					AutomaticSize = Enum.AutomaticSize.None,
					Visible = function()
						return placeholderShown() > 0.02
					end,
					Position = function()
						return UDim2.fromOffset(PLACEHOLDER_SLIDE * (1 - placeholderShown()), 0)
					end,
					Size = UDim2.fromScale(1, 1),
					TextTransparency = function()
						return 1 - placeholderShown()
					end,
					Text = function()
						return fluid.read(placeholder) or ""
					end,
					TextColor = function()
						return palette().TextMuted
					end,
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextXAlignment = alignment,
					Theme = props.Theme,
				}),
				create("TextBox")({
					Name = "TextBox",
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					PlaceholderText = "",
					ClearTextOnFocus = false,
					MultiLine = props.Arrows ~= nil,
					FontFace = font,
					TextSize = if props.Mono then Constants.TextSize - 1 else Constants.TextSize,
					TextXAlignment = alignment,
					TextTruncate = function()
						return if focused() then Enum.TextTruncate.None else Enum.TextTruncate.AtEnd
					end,
					TextColor3 = function()
						return if isDisabled() then palette().TextMuted else palette().Text
					end,
					TextEditable = function()
						return not isDisabled()
					end,
					Active = function()
						return not isDisabled()
					end,
					TextTransparency = function()
						return if showsDisplay() then 1 else 0
					end,
					bindBox,
				}),
				if props.Display then create("Frame")({
						Name = "Display",
						Size = UDim2.fromScale(1, 1),
						BackgroundTransparency = 1,
						ZIndex = 2,
						Visible = showsDisplay,
						props.Display,
					})
					else nil,
			}),
			props.Trailing,
			create("ImageButton")({
				Name = "Clear",
				LayoutOrder = 9,
				Size = UDim2.fromOffset(CLEAR_SIZE, CLEAR_SIZE),
				ImageTransparency = function()
					return 1 - clearShown()
				end,
				BackgroundTransparency = 1,
				Image = Icons.Close,
				ImageColor3 = function()
					return palette().TextMuted
				end,
				Visible = function()
					return clearShown() > 0.05
				end,
				Activated = clear,
			}),
		}),
		childrenOf(props),
	})
end

return Input
