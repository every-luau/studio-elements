--[=[
	@class LogView

	The lines of a console: a fixed-width font, a color per kind, a count for repeated
	ones and the script each one comes from. A click unfolds a message with its stack
	trace. It follows the last message until you scroll up, and only builds the ones on
	screen.

	```lua
	LogView({ Messages = messages, Query = search })
	```
]=]

const TextService = game:GetService("TextService")

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Cursor = require("@config/Cursor")
const Theme = require("@config/Theme")

const useCursor = require("@hooks/useCursor")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")

const forValues = require("@utils/forValues")
const layoutProps = require("@utils/layoutProps")
const mountWhen = require("@utils/mountWhen")
const resolveProp = require("@utils/resolveProp")

const Icon = require("@components/Icon")
const IconButton = require("@components/IconButton")
const Label = require("@components/Label")
const VirtualList = require("@components/VirtualList")

const create = fluid.create

const FONT_SIZE = 13
const LINE_HEIGHT = TextService:GetTextSize("0", FONT_SIZE, Constants.MonoFont, Vector2.new(math.huge, math.huge)).Y
const ROW_PADDING = 2
const ROW_HEIGHT = LINE_HEIGHT + ROW_PADDING * 2
const MARGIN = 8
const TIME_WIDTH = 66
const GLYPH_WIDTH = 18
const GLYPH_SIZE = 12
const SOURCE_WIDTH = 170
const NARROW = 420
const MAX_LINES = 8
const MIN_COLUMNS = 10
const TINT = 0.92
const HOVER_TINT = 0.86
const REVEAL_DELAY = 0.05
const ELLIPSIS = " \u{2026}"
const CHARACTER_WIDTH = TextService:GetTextSize(
	string.rep("0", 100),
	FONT_SIZE,
	Constants.MonoFont,
	Vector2.new(math.huge, math.huge)
).X
	/ 100

export type Kind = "Output" | "Info" | "Warning" | "Error" | "Command"

const ICONS: { [string]: string } = {
	Info = "circle-i",
	Warning = "triangle-exclamation",
	Error = "circle-x",
	Command = "chevron-large-right",
}

const TINTED = { Warning = true, Error = true }

--[=[
	@interface Message
	@within LogView
	.Text string
	.Kind Kind
	.Time number?
	.Count number?
	.Stack { string }?
	.Id number?

	`Kind` is "Output", "Info", "Warning", "Error", or "Command" for something the
	user ran. `Time` is a Unix time. `Count` is how many times the message came in a
	row. `Stack` is shown under the message when it is open. `Id` keeps a message open
	when its table is replaced, by one with a higher count for example.
]=]
export type Message = {
	Text: string,
	Kind: Kind,
	Time: number?,
	Count: number?,
	Stack: { string }?,
	Id: number?,
}

--[=[
	@interface Description
	@within LogView
	.Title string?
	.Source string?

	`Title` is shown instead of the first line, and `Source` is the text of the button
	that opens the script.
]=]
export type Description = { Title: string?, Source: string? }

--[=[
	@interface Props
	@within LogView
	.Messages CommonProps.UsedAs<{ Message }>
	.Query CommonProps.UsedAs<string>?
	.Kinds CommonProps.UsedAs<{ [Kind]: boolean }>?
	.ShowTime CommonProps.UsedAs<boolean>?
	.MaxLines CommonProps.UsedAs<number>?
	.EmptyText string?
	.Selected CommonProps.UsedAs<Message?>?
	.Describe ((message: Message) -> Description)?
	.Opened ((message: Message, line: string) -> ())?
	.Copied ((message: Message) -> ())?
	.Activated ((message: Message, line: string) -> ())?
	.MenuRequested ((message: Message, point: Vector2, line: string) -> ())?
	.Theme Theme.Palette?

	Extends `CommonProps.CommonProps`. `Query` keeps the messages that contain it, in
	their text or their stack. `Kinds` hides the kinds set to `false`.

	A message shows its first `MaxLines` lines (defaults to 8), and a click shows the others and its stack. `Opened` is a click
	on its source, or on a line of the stack: `line` is that line. `Copied` puts a copy
	button on the message under the pointer.
]=]
export type Props = CommonProps.CommonProps & {
	Messages: CommonProps.UsedAs<{ Message }>,
	Query: CommonProps.UsedAs<string>?,
	Kinds: CommonProps.UsedAs<{ [string]: boolean }>?,
	ShowTime: CommonProps.UsedAs<boolean>?,
	MaxLines: CommonProps.UsedAs<number>?,
	EmptyText: string?,
	Selected: CommonProps.UsedAs<Message?>?,
	Describe: ((message: Message) -> Description)?,
	Opened: ((message: Message, line: string) -> ())?,
	Copied: ((message: Message) -> ())?,
	Activated: ((message: Message, line: string) -> ())?,
	MenuRequested: ((message: Message, point: Vector2, line: string) -> ())?,
	Theme: Theme.Palette?,
}

const NOTHING: Description = {}

local function formatTime(time: number): string
	local date = os.date("*t", time // 1)
	return string.format("%02d:%02d:%02d", date.hour, date.min, date.sec)
end

local function firstLine(text: string): string
	return string.match(text, "^%s*([^\n]*)") or text
end

local function wrap(text: string, columns: number): { string }
	local lines: { string } = {}
	for _, line in string.split(string.gsub(text, "\t", "    "), "\n") do
		if #line <= columns then
			table.insert(lines, line)
			continue
		end

		local length = utf8.len(line)
		if not length then
			table.insert(lines, line)
			continue
		end

		for first = 1, length, columns do
			local from = utf8.offset(line, first) :: number
			local to = utf8.offset(line, math.min(first + columns, length + 1)) :: number
			table.insert(lines, string.sub(line, from, to - 1))
		end
	end

	return lines
end

local function contains(message: Message, search: string): boolean
	if string.find(string.lower(message.Text), search, 1, true) then
		return true
	end

	for _, line in message.Stack or {} do
		if string.find(string.lower(line), search, 1, true) then
			return true
		end
	end

	return false
end

--[=[
	@within LogView

	@param props LogView.Props
	@return Frame
]=]
local function LogView(props: Props)
	local palette = usePalette(props.Theme)

	local messages = resolveProp(props.Messages) :: any
	local query = resolveProp(props.Query)
	local kinds = resolveProp(props.Kinds) :: any
	local showTime = resolveProp(props.ShowTime)
	local maxLines = resolveProp(props.MaxLines)
	local selected = resolveProp(props.Selected) :: any

	local expanded = fluid.source({} :: { [any]: boolean })
	local width = fluid.source(0)
	local list: VirtualList.Controller = nil :: any
	local descriptions: { [Message]: Description } = setmetatable({}, { __mode = "k" }) :: any
	local wrapped: {
		[Message]: { Columns: number, Text: string, Lines: { string } },
	} = setmetatable({}, { __mode = "k" }) :: any

	local shown = fluid.derive(function()
		local search = string.lower(fluid.read(query) or "")
		local shownKinds = fluid.read(kinds) or {}
		local result: { Message } = {}

		for _, message: Message in fluid.read(messages) do
			if shownKinds[message.Kind] ~= false and (search == "" or contains(message, search)) then
				table.insert(result, message)
			end
		end

		return result
	end)

	local function getKey(message: Message): any
		return message.Id or message
	end

	local function describe(message: Message): Description
		if not props.Describe then
			return NOTHING
		end

		local description = descriptions[message] or props.Describe(message)
		descriptions[message] = description

		return description
	end

	local function getColor(kind: string): Color3
		local current = palette()
		return if kind == "Error" then current.Error
			elseif kind == "Warning" then current.Warning
			elseif kind == "Command" then current.TextMuted
			elseif kind == "Info" then current.Selected
			else current.Text
	end

	local function getTextLeft(): number
		return MARGIN + (if fluid.read(showTime) ~= false then TIME_WIDTH else 0) + GLYPH_WIDTH
	end

	local function getSourceWidth(): number
		return if width() < NARROW then 0 else SOURCE_WIDTH
	end

	local getColumns = fluid.derive(function(): number
		return math.max((width() - getTextLeft() - getSourceWidth() - MARGIN) // CHARACTER_WIDTH, MIN_COLUMNS)
	end)

	local function getMaxLines(): number
		return fluid.read(maxLines) or MAX_LINES
	end

	local function isExpanded(message: Message): boolean
		return expanded()[getKey(message)] == true
	end

	local function getLines(message: Message): { string }
		local columns = getColumns()
		local text = if isExpanded(message) then message.Text else describe(message).Title or message.Text
		local known = wrapped[message]

		if known and known.Columns == columns and known.Text == text then
			return known.Lines
		end

		local lines = wrap(text, columns)
		wrapped[message] = { Columns = columns, Text = text, Lines = lines }

		return lines
	end

	local function getLineCount(message: Message): number
		local count = #getLines(message)
		return if isExpanded(message) then count else math.min(count, getMaxLines())
	end

	local function getHeight(message: Message): number
		local stack = if isExpanded(message) then #(message.Stack or {}) else 0
		return (getLineCount(message) + stack) * LINE_HEIGHT + ROW_PADDING * 2
	end

	local function getShownText(message: Message): string
		local lines = getLines(message)
		local count = getLineCount(message)

		return table.concat(lines, "\n", 1, count) .. (if #lines > count then ELLIPSIS else "")
	end

	local function toggle(message: Message)
		local nextExpanded = table.clone(expanded())
		nextExpanded[getKey(message)] = if nextExpanded[getKey(message)] then nil else true

		list.Hold()
		expanded(nextExpanded)

		task.delay(
			REVEAL_DELAY,
			function()
				local index = table.find(fluid.untrack(shown), message)
				if index and fluid.untrack(expanded)[getKey(message)] then
					list.ScrollTo(index)
				end
			end
		)
	end

	local function Row(getMessage: () -> Message?)
		local hovering, bindHover = useHover()
		local setCursor = useCursor()

		local kind = fluid.derive(function(): string
			local message = getMessage()
			return if message then message.Kind else "Output"
		end)

		local isOpen = fluid.derive(function(): boolean
			local message = getMessage()
			return message ~= nil and isExpanded(message)
		end)

		local source = fluid.derive(function(): string
			local message = getMessage()
			return if message and getSourceWidth() > 0 then describe(message).Source or "" else ""
		end)

		local function getCount(): number
			local message = getMessage()
			return if message then message.Count or 1 else 1
		end

		local function isSelected(): boolean
			local message = getMessage()
			return message ~= nil and fluid.read(selected) == message
		end

		local hasMore = fluid.derive(function(): boolean
			local message = getMessage()
			return message ~= nil
				and (isExpanded(message) or message.Stack ~= nil or #getLines(message) > getMaxLines())
		end)

		fluid.effect(function()
			setCursor(if hovering() and hasMore() then Cursor.PointingHand else nil)
		end)

		local function open(line: string)
			local message = getMessage()
			if message and props.Opened then
				props.Opened(message, line)
			end
		end

		local function SourceButton()
			local hoveringSource, bindSourceHover = useHover()

			return create("TextButton")({
				Name = "Source",
				LayoutOrder = 3,
				Size = UDim2.fromScale(0, 1),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				Activated = function()
					local message = getMessage()
					if message then
						open(message.Text)
					end
				end,
				bindSourceHover,
				Label({
					Size = UDim2.fromScale(0, 1),
					AutomaticSize = Enum.AutomaticSize.X,
					Font = Constants.MonoFont,
					TextSize = FONT_SIZE,
					Text = source,
					TextColor = function()
						return if hoveringSource() then palette().Accent else palette().TextMuted
					end,
					Theme = props.Theme,
				}),
			})
		end

		local function CopyAction()
			return IconButton({
				LayoutOrder = 1,
				Size = UDim2.fromOffset(18, 18),
				Icon = "two-stacked-squares",
				IconSize = 13,
				Tooltip = "Copy",
				Visible = hovering,
				Activated = function()
					local message = getMessage()
					if message and props.Copied then
						props.Copied(message)
					end
				end,
				Theme = props.Theme,
			})
		end

		local function StackLine(entry: { Text: string }, order: () -> number)
			local line = entry.Text
			local hoveringLine, bindLineHover = useHover()

			return create("TextButton")({
				Name = "StackLine",
				LayoutOrder = order,
				Size = UDim2.new(1, 0, 0, LINE_HEIGHT),
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				Activated = function()
					open(line)
				end,
				bindLineHover,
				Label({
					Size = UDim2.fromScale(1, 1),
					AutomaticSize = Enum.AutomaticSize.None,
					Font = Constants.MonoFont,
					TextSize = FONT_SIZE,
					Text = `  {line}`,
					TextColor = function()
						return if hoveringLine() then palette().Accent else palette().TextMuted
					end,
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextXAlignment = Enum.TextXAlignment.Left,
					Theme = props.Theme,
				}),
			})
		end

		local function Stack()
			return create("Frame")({
				Name = "Stack",
				Position = function()
					local message = getMessage()
					local lines = if message then getLineCount(message) else 0
					return UDim2.fromOffset(getTextLeft(), ROW_PADDING + lines * LINE_HEIGHT)
				end,
				Size = function()
					return UDim2.new(1, -getTextLeft() - MARGIN, 0, 0)
				end,
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				create("UIListLayout")({ SortOrder = Enum.SortOrder.LayoutOrder }),
				forValues(
					function(): { { Text: string } }
						local message = getMessage()
						local entries = {}

						for index, line in if message and isOpen() then message.Stack or {} else {} do
							entries[index] = { Text = line }
						end

						return entries
					end,
					StackLine
				),
			})
		end

		return create("TextButton")({
			Name = "Message",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = function()
				return if isSelected() then palette().Accent
					elseif TINTED[kind()] then getColor(kind())
					else palette().RowHover
			end,
			BackgroundTransparency = function()
				if isSelected() then
					return 0.75
				elseif TINTED[kind()] then
					return if hovering() then HOVER_TINT else TINT
				end

				return if hovering() then 0 else 1
			end,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Text = "",
			AutoButtonColor = false,
			Activated = function()
				local message = getMessage()
				if not message then
					return
				end

				if hasMore() then
					toggle(message)
				end

				if props.Activated then
					props.Activated(message, firstLine(message.Text))
				end
			end,
			MouseButton2Up = function(x: number, y: number)
				local message = getMessage()
				if message and props.MenuRequested then
					props.MenuRequested(message, Vector2.new(x, y), firstLine(message.Text))
				end
			end,
			bindHover,
			Label({
				Name = "Time",
				Position = UDim2.fromOffset(MARGIN, ROW_PADDING),
				Size = UDim2.fromOffset(TIME_WIDTH, LINE_HEIGHT),
				AutomaticSize = Enum.AutomaticSize.None,
				Font = Constants.MonoFont,
				Text = function()
					local message = getMessage()
					return if message and message.Time then formatTime(message.Time) else ""
				end,
				TextSize = FONT_SIZE - 1,
				TextColor = "Muted",
				TextTransparency = 0.35,
				TextXAlignment = Enum.TextXAlignment.Left,
				Visible = function()
					return fluid.read(showTime) ~= false
				end,
				Theme = props.Theme,
			}),
			Icon({
				AnchorPoint = Vector2.new(0, 0.5),
				Position = function()
					return UDim2.fromOffset(getTextLeft() - GLYPH_WIDTH, ROW_HEIGHT / 2)
				end,
				Icon = function()
					return ICONS[kind()]
				end,
				IconSize = GLYPH_SIZE,
				Color = function()
					return getColor(kind())
				end,
				Visible = function()
					return ICONS[kind()] ~= nil
				end,
				Theme = props.Theme,
			}),
			Label({
				Name = "Text",
				Position = function()
					return UDim2.fromOffset(getTextLeft(), ROW_PADDING)
				end,
				Size = function()
					local message = getMessage()
					local lines = if message then getLineCount(message) else 1
					return UDim2.new(1, -getTextLeft() - getSourceWidth(), 0, lines * LINE_HEIGHT)
				end,
				AutomaticSize = Enum.AutomaticSize.None,
				Font = Constants.MonoFont,
				TextSize = FONT_SIZE,
				Text = function()
					local message = getMessage()
					return if message then getShownText(message) else ""
				end,
				TextColor = function()
					return getColor(kind())
				end,
				TextXAlignment = Enum.TextXAlignment.Left,
				TextYAlignment = Enum.TextYAlignment.Top,
				Theme = props.Theme,
			}),
			create("Frame")({
				Name = "Trailing",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -MARGIN, 0, 0),
				Size = UDim2.fromOffset(0, ROW_HEIGHT),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundTransparency = 1,
				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					HorizontalAlignment = Enum.HorizontalAlignment.Right,
					SortOrder = Enum.SortOrder.LayoutOrder,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 8),
				}),
				if props.Copied then mountWhen(hovering, CopyAction) else nil,
				Label({
					Name = "Count",
					LayoutOrder = 2,
					Font = Constants.MonoFont,
					TextSize = FONT_SIZE,
					Text = function()
						return `\u{00D7}{getCount()}`
					end,
					TextColor = "Accent",
					Visible = function()
						return getCount() > 1
					end,
					Theme = props.Theme,
				}),
				if props.Opened then mountWhen(
						function()
							return source() ~= ""
						end,
						SourceButton
					)
					else nil,
				Icon({
					LayoutOrder = 4,
					Icon = function()
						return if isOpen() then "chevron-small-up" else "chevron-small-down"
					end,
					IconSize = GLYPH_SIZE,
					Color = function()
						return palette().TextMuted
					end,
					Visible = hasMore,
					Theme = props.Theme,
				}),
			}),
			mountWhen(isOpen, Stack),
		})
	end

	return create("Frame")({
		layoutProps(props, "LogView", UDim2.fromScale(1, 1)),
		BackgroundTransparency = 1,
		fluid.changed(
			"AbsoluteSize",
			function(size: Vector2)
				width(size.X)
			end
		),
		VirtualList(
			{
				Items = shown,
				RowHeight = ROW_HEIGHT,
				GetHeight = getHeight,
				StickToBottom = true,
				EmptyText = props.EmptyText or "No messages",
				Render = Row,
				Ref = function(controller)
					list = controller
				end,
				Theme = props.Theme,
			} :: any
		),
	})
end

return LogView
