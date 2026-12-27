--[=[
	@class CodeEditor

	Editor for a piece of code: line numbers, Luau colors, an indentation that follows
	what you type, suggestions from the real API of the engine, and what is wrong
	underlined. Only the lines on screen are drawn.

	```luau
	local source = fluid.source("print(\"Hello\")")

	CodeEditor({
		Size = UDim2.new(1, 0, 0, 240),
		Value = source,
		Changed = source,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Cursor = require("@config/Cursor")
const Theme = require("@config/Theme")

const useCursor = require("@hooks/useCursor")
const useFieldStyle = require("@hooks/useFieldStyle")
const useFrame = require("@hooks/useFrame")
const useHover = require("@hooks/useHover")
const useKeys = require("@hooks/useKeys")
const usePalette = require("@hooks/usePalette")
const checkLuau = require("@utils/checkLuau")
const childrenOf = require("@utils/childrenOf")
const completeLuau = require("@utils/completeLuau")
const corner = require("@utils/corner")
const forValues = require("@utils/forValues")
const getTextSize = require("@utils/getTextSize")
const indentLuau = require("@utils/indentLuau")
const layoutProps = require("@utils/layoutProps")
const resolveProp = require("@utils/resolveProp")
const tokenizeLuau = require("@utils/tokenizeLuau")

const CompletionList = require("@components/CompletionList")
const CopyButton = require("@components/CopyButton")
const Label = require("@components/Label")
const Popover = require("@components/Popover")

const create = fluid.create

const DEFAULT_HEIGHT = 200
const TEXT_SIZE = 13
const GLYPH_HEIGHT = 13
const ROW_HEIGHT = 18
const GLYPH_OFFSET = 2
const PADDING_X = 8
const PADDING_Y = 6
const GUTTER_PADDING = 10
const MIN_DIGITS = 2
const BAR_SIZE = 6
const CARET_WIDTH = 1
const CARET_HEIGHT = 16
const BLINK = 0.53
const SELECTION_TRANSPARENCY = 0.7
const MARKER_TRANSPARENCY = 0.88
const SAMPLE = 100
const COMPLETION_WIDTH = 280
const CLICK_TIME = 0.15
const CHECK_DELAY = 0.6
const CHECKED_LENGTH = 20_000
const UNDERLINE = 1
const MESSAGE_GAP = 24
const COPY_SIZE = 22
const COPY_INSET = 4

const COLORS: { [tokenizeLuau.Kind]: string } = {
	Text = "Text",
	Keyword = "CodeKeyword",
	String = "CodeString",
	Number = "CodeNumber",
	Comment = "CodeComment",
	Function = "CodeFunction",
	Property = "CodeProperty",
	Builtin = "CodeBuiltin",
}

const ESCAPES = { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;", ["\""] = "&quot;", ["'"] = "&apos;" }

const CHARACTER_WIDTH = getTextSize(string.rep("0", SAMPLE), TEXT_SIZE, Constants.MonoFont).X / SAMPLE
const TAB_WIDTH = getTextSize(`{string.rep("\t", SAMPLE)}0`, TEXT_SIZE, Constants.MonoFont).X / SAMPLE
	- CHARACTER_WIDTH / SAMPLE

export type Marker = "Error" | "Warning"

--[=[
	@interface Props
	@within CodeEditor
	.Value CommonProps.UsedAs<string>
	.Placeholder CommonProps.UsedAs<string>?
	.Language ("Luau" | "Text")?
	.LineNumbers boolean?
	.Completion boolean?
	.Diagnostics boolean?
	.Copyable boolean?
	.Markers CommonProps.UsedAs<{ [number]: Marker }>?
	.ReadOnly CommonProps.UsedAs<boolean>?
	.Bare boolean?
	.Changed ((text: string) -> ())?
	.Committed ((text: string) -> ())?
	.Checked ((problems: { checkLuau.Problem }) -> ())?
	.FocusChanged ((focused: boolean) -> ())?
	.Ref ((box: TextBox) -> ())?
	.Theme Theme.Palette?

	`Changed` is called on every keystroke, and `Committed` when the editor loses
	the focus. `Markers` tints lines by their number, for an error to point at.
	`Language` (defaults to "Luau") set to "Text" turns the colors and the
	indentation off. `Bare` drops the border, for an editor that fills a panel.

	`Completion` (defaults to `true`) suggests the services, the members, the enums
	and the names of the code: the arrows move in the list, Tab, Enter or a click
	takes one. `Diagnostics` (defaults to `true`) underlines what is not closed and
	the methods a class does not have, and `Checked` gives the same list. `Copyable`
	adds a button that copies everything.

	:::caution
	Roblox cuts the text of a TextBox at 200,000 characters.
	:::
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<string>,
	Placeholder: CommonProps.UsedAs<string>?,
	Language: ("Luau" | "Text")?,
	LineNumbers: boolean?,
	Completion: boolean?,
	Diagnostics: boolean?,
	Copyable: boolean?,
	Markers: CommonProps.UsedAs<{ [number]: Marker }>?,
	ReadOnly: CommonProps.UsedAs<boolean>?,
	Bare: boolean?,
	Changed: ((text: string) -> ())?,
	Committed: ((text: string) -> ())?,
	Checked: ((problems: { checkLuau.Problem }) -> ())?,
	FocusChanged: ((focused: boolean) -> ())?,
	Ref: ((box: TextBox) -> ())?,
	Theme: Theme.Palette?,
}

local function getWidth(text: string): number
	local _, tabs = string.gsub(text, "\t", "")
	local characters = utf8.len(text) or #text

	return (characters - tabs) * CHARACTER_WIDTH + tabs * TAB_WIDTH
end

local function getTop(line: number): number
	return PADDING_Y + (line - 1) * ROW_HEIGHT
end

local function getLineAt(text: string, position: number): (string, string)
	local before = string.sub(text, 1, position - 1)
	local line = string.match(before, "[^\n]*$") :: string
	local previous = string.match(string.sub(before, 1, #before - #line - 1), "[^\n]*$") :: string

	return line, previous
end

--[=[
	@within CodeEditor

	@param props CodeEditor.Props
	@return Frame
]=]
local function CodeEditor(props: Props)
	local palette = usePalette(props.Theme)

	local value = resolveProp(props.Value) :: any
	local placeholder = resolveProp(props.Placeholder)
	local markers = resolveProp(props.Markers) :: any
	local readOnly = resolveProp(props.ReadOnly)
	local isLuau = props.Language ~= "Text"

	local hovering, bindHover = useHover()
	local setCursor = useCursor()
	local focused = fluid.source(false)
	local text = fluid.source("")
	local caret = fluid.source(1)
	local anchor = fluid.source(-1)
	local canvas = fluid.source(Vector2.zero)
	local view = fluid.source(Vector2.zero)
	local blink = fluid.source(0)
	local scroller: ScrollingFrame? = nil
	local textBox: TextBox? = nil

	local completion = fluid.source(nil :: completeLuau.Completion?)
	local suggestions = fluid.source({} :: { any })
	local highlighted = fluid.source(1)
	local problems = fluid.source({} :: { checkLuau.Problem })
	local isTyping = false
	local isPadded = false
	local seenText = ""
	local lastClick = 0
	local arrows = 0

	local function isReadOnly(): boolean
		return fluid.read(readOnly) == true
	end

	local function currentValue(): string
		return fluid.read(value) or ""
	end

	local lines = fluid.derive(function()
		return string.split(text(), "\n")
	end)

	local starts = fluid.derive(function()
		local result: { number } = {}
		local position = 1

		for index, line in lines() do
			result[index] = position
			position += #line + 1
		end

		return result
	end)

	local tokens = fluid.derive(function()
		return if isLuau then tokenizeLuau(text()) else {}
	end)

	local widest = fluid.derive(function()
		local width = 0
		for _, line in lines() do
			width = math.max(width, getWidth(line))
		end

		return width
	end)

	local function locate(position: number): (number, number)
		local list = starts()
		local low, high = 1, #list

		while low < high do
			local middle = (low + high + 1) // 2
			if list[middle] <= position then
				low = middle
			else
				high = middle - 1
			end
		end

		return low, position - list[low]
	end

	local caretPoint = fluid.derive(function()
		local line, column = locate(math.max(caret(), 1))
		local content = lines()[line] or ""

		return Vector2.new(PADDING_X + getWidth(string.sub(content, 1, column)), getTop(line))
	end)

	local caretLine = fluid.derive(function()
		return (locate(math.max(caret(), 1)))
	end)

	local function getSelection(): (number, number)
		local from, to = anchor(), caret()
		if from < 1 or to < 1 then
			return 0, 0
		end

		return math.min(from, to), math.max(from, to)
	end

	local slots = fluid.derive(function()
		local list: { number } = {}
		for slot = 1, math.ceil(view().Y / ROW_HEIGHT) + 1 do
			list[slot] = slot
		end

		return list
	end)

	local first = fluid.derive(function()
		return math.max(canvas().Y - PADDING_Y, 0) // ROW_HEIGHT + 1
	end)

	local function useLine(slot: number): () -> number
		return fluid.derive(function()
			return first() + (slot - first()) % #slots()
		end)
	end

	local function isOnScreen(line: number): boolean
		return line <= #lines()
	end

	local function getProblem(line: number): checkLuau.Problem?
		for _, problem in problems() do
			if problem.Line == line then
				return problem
			end
		end

		return nil
	end

	local function getProblemColor(line: number): Color3?
		local problem = getProblem(line)
		return if problem then (palette() :: any)[problem.Kind] else nil
	end

	local function getMarker(line: number): Color3?
		local kind = (fluid.read(markers) or {})[line]
		return if kind then (palette() :: any)[kind] else nil
	end

	local function getRichText(line: number): string
		local pieces: { string } = {}
		for _, token in tokens()[line] or {} do
			local color: Color3 = (palette() :: any)[COLORS[token.Kind]]
			local content = string.gsub(token.Text, "[&<>\"']", ESCAPES)

			table.insert(pieces, `<font color="#{color:ToHex()}">{content}</font>`)
		end

		return table.concat(pieces)
	end

	local function getGutterWidth(): number
		if props.LineNumbers == false then
			return 0
		end

		local digits = math.max(#tostring(#lines()), MIN_DIGITS)
		return math.ceil(digits * CHARACTER_WIDTH) + GUTTER_PADDING * 2
	end

	local function getCanvasSize(): Vector2
		local width = PADDING_X * 2 + widest() + CHARACTER_WIDTH
		local height = PADDING_Y * 2 + #lines() * ROW_HEIGHT

		return Vector2.new(math.max(width, view().X), math.max(height, view().Y))
	end

	local function revealCaret()
		if not scroller or not focused() then
			return
		end

		local point = caretPoint()
		local current = scroller.CanvasPosition
		local size = view()

		local x = math.clamp(current.X, point.X + PADDING_X - size.X, math.max(point.X - PADDING_X, 0))
		local y = math.clamp(current.Y, point.Y + ROW_HEIGHT + PADDING_Y - size.Y, math.max(point.Y - PADDING_Y, 0))

		scroller.CanvasPosition = Vector2.new(math.max(x, 0), math.max(y, 0))
	end

	local function getText(box: TextBox): string
		if isPadded and string.sub(box.Text, -1) == "\n" then
			return string.sub(box.Text, 1, -2)
		end

		return box.Text
	end

	local function setText(box: TextBox, nextText: string)
		isPadded = false
		box.Text = nextText
	end

	local function setPadded(box: TextBox, padded: boolean)
		if padded == isPadded then
			return
		end

		local position, start = box.CursorPosition, box.SelectionStart
		local current = getText(box)

		isPadded = padded
		box.Text = if padded then current .. "\n" else current
		box.CursorPosition = math.min(position, #current + 1)
		box.SelectionStart = start
		seenText = box.Text
	end

	local function replace(box: TextBox, from: number, to: number, content: string)
		local current = getText(box)
		setText(box, string.sub(current, 1, from - 1) .. content .. string.sub(current, to))
		box.SelectionStart = -1
		box.CursorPosition = from + #content
	end

	local function indent(box: TextBox)
		local position = box.CursorPosition
		if not isLuau or not box:IsFocused() or position < 1 then
			return
		end

		local current = getText(box)
		local line, previous = getLineAt(current, position)

		if line == "" and string.sub(current, position - 1, position - 1) == "\n" then
			local content = indentLuau.after(previous)
			if content ~= "" then
				replace(box, position, position, content)
			end
		elseif indentLuau.isTooDeep(line, previous) then
			local start = position - #line
			setText(box, string.sub(current, 1, start - 1) .. string.sub(current, start + 1))
			box.CursorPosition = position - 1
		end
	end

	local function closeCompletion()
		if completion() then
			completion(nil)
		end

		if textBox then
			setPadded(textBox, false)
		end
	end

	local function updateCompletion(box: TextBox)
		if not isLuau or props.Completion == false or isReadOnly() then
			return
		end

		if not box:IsFocused() or box.CursorPosition < 1 or box.SelectionStart > 0 then
			closeCompletion()
			return
		end

		local nextCompletion = completeLuau.suggest(getText(box), tokens(), box.CursorPosition)
		if not nextCompletion then
			closeCompletion()
			return
		end

		suggestions(nextCompletion.Items)
		highlighted(1)
		completion(nextCompletion)
		setPadded(box, locate(box.CursorPosition) == #lines())
	end

	local function accept(box: TextBox, before: string)
		local current = completion()
		local item = if current then current.Items[highlighted()] else nil

		closeCompletion()

		if not current or not item then
			return
		end

		local after = string.sub(before, current.From + #current.Prefix)
		setText(box, string.sub(before, 1, current.From - 1) .. item.Name .. after)
		box.SelectionStart = -1
		box.CursorPosition = current.From + #item.Name
	end

	local function moveHighlight(direction: number)
		local count = #suggestions()
		if count > 0 then
			highlighted((highlighted() - 1 + direction) % count + 1)
		end
	end

	local function setCaret(position: number)
		caret(position)
		blink(0)
		task.defer(revealCaret)
	end

	local function onTyped(box: TextBox, before: string)
		isTyping = false
		seenText = box.Text

		local position = box.CursorPosition
		setCaret(position)

		local character = string.sub(getText(box), position - 1, position - 1)
		if completion() and (character == "\n" or character == "\t") then
			accept(box, before)
			return
		end

		indent(box)
		updateCompletion(box)
	end

	local function onArrow(direction: number)
		if not completion() then
			return
		end

		local handled = arrows

		task.delay(
			0.05,
			function()
				if completion() and arrows == handled then
					moveHighlight(direction)
				end
			end
		)
	end

	local function isArrow(position: number): boolean
		if not completion() or isTyping or position < 1 or os.clock() - lastClick < CLICK_TIME then
			return false
		end

		local previous = caret()
		local crossed = string.sub(seenText, math.min(position, previous), math.max(position, previous) - 1)
		local _, newlines = string.gsub(crossed, "\n", "")

		return newlines == 1
	end

	local function onCaretMoved(box: TextBox)
		local position = box.CursorPosition
		if position == caret() then
			return
		end

		if not isArrow(position) then
			setCaret(position)

			if completion() and not isTyping then
				task.defer(updateCompletion, box)
			end

			return
		end

		local before = seenText

		task.defer(function()
			if box.CursorPosition ~= position then
				return
			end

			if box.Text ~= before or not completion() then
				setCaret(position)
				return
			end

			local previous = caret()
			arrows += 1
			moveHighlight(if position > previous then 1 else -1)
			box.CursorPosition = previous
		end)
	end

	local function insertTab(box: TextBox)
		local before = getText(box)

		task.defer(function()
			if not box:IsFocused() or getText(box) ~= before or isReadOnly() then
				return
			end

			if completion() then
				accept(box, before)
				return
			end

			local from, to = box.CursorPosition, box.CursorPosition

			if box.SelectionStart > 0 then
				from, to = math.min(from, box.SelectionStart), math.max(to, box.SelectionStart)
			end

			replace(box, from, to, "\t")
		end)
	end

	local style = useFieldStyle(
		palette,
		{
			Hovering = function()
				return false
			end,
			Focused = focused,
			Disabled = function()
				return false
			end,
		}
	)

	useFrame(
		focused,
		function(deltaTime)
			blink((blink() + deltaTime) % (BLINK * 2))
		end
	)

	fluid.effect(function()
		setCursor(if hovering() then Cursor.IBeam else nil)
	end)

	local bindBox = fluid.action(function(instance: Instance)
		local box = instance :: TextBox
		textBox = box

		fluid.effect(function()
			local nextText = currentValue()
			if getText(box) ~= nextText then
				setText(box, nextText)
			end
		end)

		fluid.cleanup(
			box:GetPropertyChangedSignal("Text"):Connect(function()
				local before = text()
				local current = getText(box)
				seenText = box.Text

				if current == before then
					return
				end

				local typed = box:IsFocused() and #current == #before + 1
				text(current)

				if props.Changed and box:IsFocused() and current ~= currentValue() then
					props.Changed(current)
				end

				if typed then
					isTyping = true
					task.defer(onTyped, box, before)
				elseif completion() then
					task.defer(updateCompletion, box)
				end
			end)
		)

		fluid.cleanup(
			box:GetPropertyChangedSignal("CursorPosition"):Connect(function()
				onCaretMoved(box)
			end)
		)

		fluid.cleanup(
			box:GetPropertyChangedSignal("SelectionStart"):Connect(function()
				anchor(box.SelectionStart)
			end)
		)

		fluid.cleanup(
			box.Focused:Connect(function()
				focused(true)
				caret(box.CursorPosition)

				if props.FocusChanged then
					props.FocusChanged(true)
				end
			end)
		)

		fluid.cleanup(
			box.FocusLost:Connect(function()
				focused(false)
				closeCompletion()

				if props.Committed then
					props.Committed(getText(box))
				end

				setText(box, currentValue())

				if props.FocusChanged then
					props.FocusChanged(false)
				end
			end)
		)

		fluid.cleanup(
			box.InputBegan:Connect(function(input: InputObject)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					lastClick = os.clock()
					closeCompletion()
				end
			end)
		)

		text(currentValue())

		if props.Ref then
			props.Ref(box)
		end
	end)

	local function LineNumber(slot: number)
		local line = useLine(slot)
		return Label({
			Name = "Number",
			AutomaticSize = Enum.AutomaticSize.None,
			Position = function()
				return UDim2.fromOffset(0, getTop(line()) - canvas().Y)
			end,
			Size = UDim2.new(1, -GUTTER_PADDING, 0, ROW_HEIGHT),
			Visible = function()
				return isOnScreen(line())
			end,
			Text = function()
				return tostring(line())
			end,
			TextColor = function()
				local isCurrent = focused() and caretLine() == line()
				return getMarker(line())
					or getProblemColor(line())
					or (if isCurrent then palette().Text else palette().TextMuted)
			end,
			TextTransparency = function()
				local isCurrent = focused() and caretLine() == line()
				return if isCurrent or getMarker(line()) or getProblem(line()) then 0 else 0.35
			end,
			Font = Constants.MonoFont,
			TextSize = TEXT_SIZE - 1,
			TextXAlignment = Enum.TextXAlignment.Right,
			Theme = props.Theme,
		})
	end

	local function Marked(slot: number)
		local line = useLine(slot)
		return create("Frame")({
			Name = "Marker",
			Position = function()
				return UDim2.fromOffset(0, getTop(line()) - canvas().Y)
			end,
			Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
			BackgroundColor3 = function()
				return getMarker(line()) or palette().Background
			end,
			BackgroundTransparency = MARKER_TRANSPARENCY,
			BorderSizePixel = 0,
			Visible = function()
				return isOnScreen(line()) and getMarker(line()) ~= nil
			end,
		})
	end

	local function Selected(slot: number)
		local line = useLine(slot)

		local span = fluid.derive(function()
			local from, to = getSelection()
			local start = starts()[line()]
			local content = lines()[line()]

			if from == to or not start or to <= start or from > start + #content then
				return Vector2.zero
			end

			local left = getWidth(string.sub(content, 1, math.max(from - start, 0)))
			local right = getWidth(string.sub(content, 1, to - start))
			local newline = if to > start + #content then CHARACTER_WIDTH else 0

			return Vector2.new(left, right + newline)
		end)

		return create("Frame")({
			Name = "Selection",
			Position = function()
				return UDim2.fromOffset(PADDING_X + span().X, getTop(line()))
			end,
			Size = function()
				return UDim2.fromOffset(span().Y - span().X, ROW_HEIGHT)
			end,
			BackgroundColor3 = function()
				return palette().Accent
			end,
			BackgroundTransparency = SELECTION_TRANSPARENCY,
			BorderSizePixel = 0,
			Visible = function()
				return focused() and span().Y > span().X
			end,
		})
	end

	local function Line(slot: number)
		local line = useLine(slot)
		return Label({
			Name = "Line",
			AutomaticSize = Enum.AutomaticSize.None,
			Position = function()
				return UDim2.fromOffset(PADDING_X, getTop(line()) + GLYPH_OFFSET)
			end,
			Size = UDim2.new(1, -PADDING_X, 0, GLYPH_HEIGHT),
			Visible = function()
				return isOnScreen(line())
			end,
			RichText = isLuau,
			Text = function()
				return if isLuau then getRichText(line()) else lines()[line()] or ""
			end,
			Font = Constants.MonoFont,
			FontWeight = Enum.FontWeight.Regular,
			TextSize = TEXT_SIZE,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top,
			ZIndex = 2,
			Theme = props.Theme,
		})
	end

	local function Underline(slot: number)
		local line = useLine(slot)

		local function getSpan(): (number, number)
			local problem = getProblem(line())
			local content = lines()[line()]

			if not problem or not content then
				return 0, 0
			end

			local left = getWidth(string.sub(content, 1, problem.From - 1))
			local right = getWidth(string.sub(content, 1, problem.To))

			return left, math.max(right - left, CHARACTER_WIDTH)
		end

		local function getColor(): Color3
			return getProblemColor(line()) or palette().Error
		end

		local function isShown(): boolean
			return isOnScreen(line()) and getProblem(line()) ~= nil
		end

		return create("Frame")({
			Name = "Problem",
			Position = function()
				return UDim2.fromOffset(PADDING_X, getTop(line()))
			end,
			Size = UDim2.new(1, -PADDING_X, 0, ROW_HEIGHT),
			BackgroundTransparency = 1,
			Visible = isShown,
			create("Frame")({
				Name = "Underline",
				AnchorPoint = Vector2.new(0, 1),
				Position = function()
					return UDim2.new(0, getSpan(), 1, -1)
				end,
				Size = function()
					local _, width = getSpan()
					return UDim2.fromOffset(width, UNDERLINE)
				end,
				BackgroundColor3 = getColor,
				BorderSizePixel = 0,
			}),
			Label({
				Name = "Message",
				Position = function()
					return UDim2.fromOffset(getWidth(lines()[line()] or "") + MESSAGE_GAP, 0)
				end,
				Size = UDim2.fromScale(0, 1),
				AutomaticSize = Enum.AutomaticSize.X,
				Text = function()
					local problem = getProblem(line())
					return if problem then problem.Text else ""
				end,
				TextColor = getColor,
				TextSize = TEXT_SIZE,
				TextTransparency = 0.2,
				Theme = props.Theme,
			}),
		})
	end

	local function getCompletionPoint(): Vector2
		if not scroller then
			return Vector2.zero
		end

		local current = completion()
		local column = if current then #current.Prefix * CHARACTER_WIDTH else 0
		local point = caretPoint() - canvas()

		return scroller.AbsolutePosition + Vector2.new(point.X - column, point.Y + ROW_HEIGHT / 2)
	end

	if isLuau and props.Diagnostics ~= false then
		local revision = 0

		fluid.effect(function()
			local source = text()
			local tokenized = tokens()

			revision += 1
			local expected = revision

			local thread = task.delay(
				CHECK_DELAY,
				function()
					if expected ~= revision then
						return
					end

					local found = checkLuau(tokenized)
					if #found == 0 and #source <= CHECKED_LENGTH then
						for _, unknown in completeLuau.findUnknownMethods(source, tokenized) do
							table.insert(
								found,
								{
									Line = unknown.Line,
									From = unknown.From,
									To = unknown.To,
									Text = `{unknown.Class} has no method "{unknown.Name}"`,
									Kind = "Warning",
								}
							)
						end
					end

					problems(found)

					if props.Checked then
						props.Checked(found)
					end
				end
			)

			fluid.cleanup(function()
				if coroutine.status(thread) == "suspended" then
					task.cancel(thread)
				end
			end)
		end)
	end

	return create("Frame")({
		layoutProps(props, "CodeEditor", UDim2.new(1, 0, 0, DEFAULT_HEIGHT)),
		BackgroundColor3 = function()
			return palette().Background
		end,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		bindHover,
		useKeys(function(key)
			if not textBox or not textBox:IsFocused() then
				return
			end

			if key == Enum.KeyCode.Tab then
				insertTab(textBox)
			elseif key == Enum.KeyCode.Down then
				onArrow(1)
			elseif key == Enum.KeyCode.Up then
				onArrow(-1)
			end
		end),
		if props.Bare then nil else corner(),
		if props.Bare then nil
			else create("UIStroke")({
				Color = style.Border,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
		create("Frame")({
			Name = "CurrentLine",
			Position = function()
				return UDim2.fromOffset(0, getTop(caretLine()) - canvas().Y)
			end,
			Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
			BackgroundColor3 = function()
				return palette().RowHover
			end,
			BorderSizePixel = 0,
			Visible = focused,
		}),
		create("Frame")({
			Name = "Markers",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			forValues(slots, Marked),
		}),
		create("Frame")({
			Name = "Gutter",
			Size = function()
				return UDim2.new(0, getGutterWidth(), 1, 0)
			end,
			BackgroundTransparency = 1,
			Visible = props.LineNumbers ~= false,
			forValues(slots, LineNumber),
			create("Frame")({
				Name = "Line",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(1, 0),
				Size = UDim2.new(0, 1, 1, 0),
				BackgroundColor3 = function()
					return palette().RowLine
				end,
				BorderSizePixel = 0,
			}),
		}),
		create("ScrollingFrame")({
			Name = "Scroller",
			Position = function()
				return UDim2.fromOffset(getGutterWidth(), 0)
			end,
			Size = function()
				return UDim2.new(1, -getGutterWidth(), 1, 0)
			end,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollingDirection = Enum.ScrollingDirection.XY,
			ScrollBarThickness = BAR_SIZE,
			ScrollBarImageColor3 = function()
				return palette().ScrollbarThumb
			end,
			CanvasSize = function()
				local size = getCanvasSize()
				return UDim2.fromOffset(size.X, size.Y)
			end,
			fluid.changed("AbsoluteSize", view),
			fluid.changed("CanvasPosition", canvas),
			fluid.action(function(instance: Instance)
				scroller = instance :: ScrollingFrame
			end),
			create("Frame")({
				Name = "Page",
				Size = function()
					local size = getCanvasSize()
					return UDim2.fromOffset(size.X, size.Y)
				end,
				BackgroundTransparency = 1,
				forValues(slots, Selected),
				forValues(slots, Line),
				forValues(slots, Underline),
				Label({
					Name = "Placeholder",
					AutomaticSize = Enum.AutomaticSize.None,
					Position = UDim2.fromOffset(PADDING_X, PADDING_Y),
					Size = UDim2.new(1, -PADDING_X, 0, ROW_HEIGHT),
					Visible = function()
						return text() == ""
					end,
					Text = function()
						return fluid.read(placeholder) or ""
					end,
					TextColor = "Muted",
					Font = Constants.MonoFont,
					TextSize = TEXT_SIZE,
					TextXAlignment = Enum.TextXAlignment.Left,
					Theme = props.Theme,
				}),
				create("TextBox")({
					Name = "TextBox",
					Position = UDim2.fromOffset(PADDING_X, PADDING_Y + GLYPH_OFFSET),
					Size = UDim2.new(1, -PADDING_X, 1, -PADDING_Y - GLYPH_OFFSET),
					BackgroundTransparency = 1,
					PlaceholderText = "",
					ClearTextOnFocus = false,
					MultiLine = true,
					FontFace = Font.fromEnum(Constants.MonoFont),
					TextSize = TEXT_SIZE,
					LineHeight = ROW_HEIGHT / GLYPH_HEIGHT,
					TextTransparency = 1,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextYAlignment = Enum.TextYAlignment.Top,
					TextEditable = function()
						return not isReadOnly()
					end,
					ZIndex = 3,
					bindBox,
				}),
				create("Frame")({
					Name = "Caret",
					Position = function()
						local point = caretPoint()
						return UDim2.fromOffset(point.X, point.Y + (ROW_HEIGHT - CARET_HEIGHT) / 2)
					end,
					Size = UDim2.fromOffset(CARET_WIDTH, CARET_HEIGHT),
					BackgroundColor3 = function()
						return palette().Text
					end,
					BorderSizePixel = 0,
					ZIndex = 4,
					Visible = function()
						return focused() and caret() > 0 and blink() < BLINK
					end,
				}),
			}),
		}),
		if isLuau and props.Completion ~= false then Popover({
				Name = "Completion",
				Open = function()
					return focused() and completion() ~= nil
				end,
				Passive = true,
				Point = getCompletionPoint,
				Gap = ROW_HEIGHT / 2 + 2,
				Fill = "Background",
				Width = COMPLETION_WIDTH,
				Theme = props.Theme,
				Dismissed = closeCompletion,
				Render = function()
					return CompletionList({
						Items = suggestions,
						Highlighted = highlighted,
						HighlightChanged = highlighted,
						Activated = function(index)
							local box = textBox
							if not box then
								return
							end

							highlighted(index)
							accept(box, getText(box))

							task.defer(function()
								local position = box.CursorPosition
								box:CaptureFocus()

								if position > 0 then
									box.CursorPosition = position
								end
							end)
						end,
						Theme = props.Theme,
					})
				end,
			})
			else nil,
		if props.Copyable then CopyButton(
				{
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -COPY_INSET - BAR_SIZE, 0, COPY_INSET),
					Size = UDim2.fromOffset(COPY_SIZE, COPY_SIZE),
					ZIndex = 5,
					Visible = function()
						return text() ~= ""
					end,
					Value = text,
					Tooltip = "Copy the code",
					Theme = props.Theme,
				} :: any
			)
			else nil,
		childrenOf(props),
	})
end

return CodeEditor
