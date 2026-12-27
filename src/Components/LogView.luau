--[=[
	@class LogView

	List of messages made to be read: a color and an icon per kind, a count for
	repeated ones, a button that opens the script, and the whole text with its stack
	trace when a message is clicked. It follows the last message until you scroll up,
	and only builds the ones on screen.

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
const useFade = require("@hooks/useFade")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")

const corner = require("@utils/corner")
const forValues = require("@utils/forValues")
const layoutProps = require("@utils/layoutProps")
const mountWhen = require("@utils/mountWhen")
const resolveProp = require("@utils/resolveProp")

const Icon = require("@components/Icon")
const IconButton = require("@components/IconButton")
const Label = require("@components/Label")
const VirtualList = require("@components/VirtualList")

const create = fluid.create

const ROW_HEIGHT = 30
const ROW_GAP = 3
const HEADER_HEIGHT = ROW_HEIGHT - ROW_GAP
const MARGIN = 6
const PADDING = 10
const ICON_SIZE = 16
const ICON_GAP = 10
const TIME_WIDTH = 56
const BAR_WIDTH = 3
const STACK_HEIGHT = 20
const DETAIL_PADDING = 8
const TINT = 0.9
const REVEAL_DELAY = 0.05
const HOVER_TINT = 0.84

export type Kind = "Output" | "Info" | "Warning" | "Error" | "Command"

const ICONS: { [string]: string } = {
	Output = "speech-bubble-align-left",
	Info = "circle-i",
	Warning = "triangle-exclamation",
	Error = "circle-x",
	Command = "chevron-large-right",
}

const TINTED = { Warning = true, Error = true, Command = true }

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

	A click opens a message to show all of its text and its stack. `Opened` is a click
	on its source, or on a line of the stack: `line` is that line. `Copied` puts a copy
	button on the message under the pointer.
]=]
export type Props = CommonProps.CommonProps & {
	Messages: CommonProps.UsedAs<{ Message }>,
	Query: CommonProps.UsedAs<string>?,
	Kinds: CommonProps.UsedAs<{ [string]: boolean }>?,
	ShowTime: CommonProps.UsedAs<boolean>?,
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
	local selected = resolveProp(props.Selected) :: any

	local expanded = fluid.source({} :: { [any]: boolean })
	local width = fluid.source(0)
	local list: VirtualList.Controller = nil :: any
	local descriptions: { [Message]: Description } = setmetatable({}, { __mode = "k" }) :: any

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
			elseif kind == "Command" then current.Accent
			elseif kind == "Info" then current.Selected
			else current.TextMuted
	end

	local function getTextHeight(message: Message): number
		local room = math.max(width() - (MARGIN + PADDING + BAR_WIDTH) * 2, 50)
		return TextService:GetTextSize(message.Text, Constants.TextSize, Constants.Font, Vector2.new(room, math.huge)).Y
			+ 4
	end

	local function getHeight(message: Message): number
		if not expanded()[getKey(message)] then
			return ROW_HEIGHT
		end

		return ROW_HEIGHT + getTextHeight(message) + #(message.Stack or {}) * STACK_HEIGHT + DETAIL_PADDING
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
		local hoverFade = useFade(hovering, getMessage)
		local setCursor = useCursor()
		local trailingWidth = fluid.source(0)

		local kind = fluid.derive(function(): string
			local message = getMessage()
			return if message then message.Kind else "Output"
		end)

		local isOpen = fluid.derive(function(): boolean
			local message = getMessage()
			return message ~= nil and expanded()[getKey(message)] == true
		end)

		local source = fluid.derive(function(): string
			local message = getMessage()
			return if message then describe(message).Source or "" else ""
		end)

		local function getCount(): number
			local message = getMessage()
			return if message then message.Count or 1 else 1
		end

		local function isSelected(): boolean
			local message = getMessage()
			return message ~= nil and fluid.read(selected) == message
		end

		local function hasMore(): boolean
			local message = getMessage()
			return message ~= nil and (message.Stack ~= nil or string.find(message.Text, "\n", 1, true) ~= nil)
		end

		local function hasTime(): boolean
			return fluid.read(showTime) ~= false
		end

		local function getIconLeft(): number
			return PADDING + BAR_WIDTH + (if hasTime() then TIME_WIDTH else 0)
		end

		local function getTextLeft(): number
			return getIconLeft() + ICON_SIZE + ICON_GAP
		end

		fluid.effect(function()
			setCursor(if hovering() then Cursor.PointingHand else nil)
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
				LayoutOrder = 2,
				Size = UDim2.fromOffset(0, 20),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundColor3 = function()
					return if hoveringSource() then palette().Accent else palette().SurfaceHover
				end,
				BorderSizePixel = 0,
				Text = "",
				AutoButtonColor = false,
				Visible = function()
					return source() ~= ""
				end,
				Activated = function()
					local message = getMessage()
					if message then
						open(message.Text)
					end
				end,
				bindSourceHover,
				corner(),
				create("UIPadding")({
					PaddingLeft = UDim.new(0, 7),
					PaddingRight = UDim.new(0, 7),
				}),
				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					SortOrder = Enum.SortOrder.LayoutOrder,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 5),
				}),
				Icon({
					LayoutOrder = 1,
					Icon = "arrow-up-right-from-square",
					IconSize = 12,
					Theme = props.Theme,
				}),
				Label({ LayoutOrder = 2, Text = source, Theme = props.Theme }),
			})
		end

		local function CopyAction()
			return IconButton({
				LayoutOrder = 3,
				Size = UDim2.fromOffset(20, 20),
				Icon = "two-stacked-squares",
				IconSize = 14,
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
				LayoutOrder = function()
					return order() + 1
				end,
				Size = UDim2.new(1, 0, 0, STACK_HEIGHT),
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				Activated = function()
					open(line)
				end,
				bindLineHover,
				Icon({
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.fromScale(0, 0.5),
					Icon = "code",
					IconSize = 12,
					Color = function()
						return if hoveringLine() then palette().Accent else palette().TextMuted
					end,
					Theme = props.Theme,
				}),
				Label({
					Position = UDim2.fromOffset(18, 0),
					Size = UDim2.new(1, -18, 1, 0),
					AutomaticSize = Enum.AutomaticSize.None,
					Text = line,
					TextColor = function()
						return if hoveringLine() then palette().Text else palette().TextMuted
					end,
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextXAlignment = Enum.TextXAlignment.Left,
					Theme = props.Theme,
				}),
			})
		end

		local function Details()
			return create("Frame")({
				Name = "Details",
				Position = UDim2.fromOffset(PADDING + BAR_WIDTH, HEADER_HEIGHT),
				Size = UDim2.new(1, -(PADDING + BAR_WIDTH) * 2, 1, -HEADER_HEIGHT),
				BackgroundTransparency = 1,
				ClipsDescendants = true,
				Visible = isOpen,
				create("UIListLayout")({ SortOrder = Enum.SortOrder.LayoutOrder }),
				Label({
					LayoutOrder = 1,
					Size = function()
						local message = getMessage()
						return UDim2.new(1, 0, 0, if message and isOpen() then getTextHeight(message) else 0)
					end,
					AutomaticSize = Enum.AutomaticSize.None,
					Text = function()
						local message = getMessage()
						return if message then message.Text else ""
					end,
					TextWrapped = true,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextYAlignment = Enum.TextYAlignment.Top,
					Theme = props.Theme,
				}),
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
			Position = UDim2.fromOffset(MARGIN, 0),
			Size = UDim2.new(1, -MARGIN * 2, 1, -ROW_GAP),
			BackgroundColor3 = function()
				return if isSelected() then palette().Accent
					elseif TINTED[kind()] then getColor(kind())
					else palette().RowHover
			end,
			BackgroundTransparency = function()
				if isSelected() then
					return 0.75
				elseif TINTED[kind()] then
					return TINT + (HOVER_TINT - TINT) * hoverFade()
				end

				return if isOpen() then 0 else 1 - hoverFade()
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

				toggle(message)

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
			corner(5),
			create("Frame")({
				Name = "Bar",
				Position = UDim2.fromOffset(0, 5),
				Size = UDim2.new(0, BAR_WIDTH, 1, -10),
				BackgroundColor3 = function()
					return getColor(kind())
				end,
				BorderSizePixel = 0,
				Visible = function()
					return TINTED[kind()] == true
				end,
				corner(2),
			}),
			Label({
				Name = "Time",
				Position = UDim2.fromOffset(PADDING + BAR_WIDTH, 0),
				Size = UDim2.fromOffset(TIME_WIDTH, HEADER_HEIGHT),
				AutomaticSize = Enum.AutomaticSize.None,
				Text = function()
					local message = getMessage()
					return if message and message.Time then formatTime(message.Time) else ""
				end,
				TextSize = Constants.TextSize - 1,
				TextColor = "Muted",
				TextXAlignment = Enum.TextXAlignment.Left,
				Visible = hasTime,
				Theme = props.Theme,
			}),
			Icon({
				AnchorPoint = Vector2.new(0, 0.5),
				Position = function()
					return UDim2.fromOffset(getIconLeft(), HEADER_HEIGHT / 2)
				end,
				Icon = function()
					return ICONS[kind()]
				end,
				IconSize = ICON_SIZE,
				Color = function()
					return getColor(kind())
				end,
				Theme = props.Theme,
			}),
			Label({
				Name = "Text",
				Position = function()
					return UDim2.fromOffset(getTextLeft(), 0)
				end,
				Size = function()
					return UDim2.new(1, -getTextLeft() - trailingWidth() - PADDING * 2, 0, HEADER_HEIGHT)
				end,
				AutomaticSize = Enum.AutomaticSize.None,
				Font = function()
					return if kind() == "Command" then Constants.MonoFont else Constants.Font
				end,
				Text = function()
					local message = getMessage()
					return if message then describe(message).Title or firstLine(message.Text) else ""
				end,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = Enum.TextXAlignment.Left,
				Theme = props.Theme,
			}),
			create("Frame")({
				Name = "Trailing",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -PADDING, 0, 0),
				Size = UDim2.fromOffset(0, HEADER_HEIGHT),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundTransparency = 1,
				fluid.changed(
					"AbsoluteSize",
					function(size: Vector2)
						trailingWidth(size.X)
					end
				),
				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					SortOrder = Enum.SortOrder.LayoutOrder,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, 6),
				}),
				Label({
					Name = "Count",
					LayoutOrder = 1,
					Text = function()
						return `\u{00D7}{getCount()}`
					end,
					TextColor = "Muted",
					FontWeight = Enum.FontWeight.SemiBold,
					Visible = function()
						return getCount() > 1
					end,
					Theme = props.Theme,
				}),
				if props.Opened then SourceButton() else nil,
				if props.Copied then mountWhen(hovering, CopyAction) else nil,
				Icon({
					LayoutOrder = 4,
					Icon = function()
						return if isOpen() then "chevron-small-up" else "chevron-small-down"
					end,
					IconSize = 14,
					Color = function()
						return palette().TextMuted
					end,
					Visible = hasMore,
					Theme = props.Theme,
				}),
			}),
			mountWhen(isOpen, Details),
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
