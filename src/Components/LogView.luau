--[=[
	@class LogView

	List of messages laid out like Studio's Output: a color per kind, the time, a
	count for repeated messages, and a view that follows the last line until you
	scroll up. Only the lines on screen are built.

	```lua
	LogView({ Messages = messages, Query = search })
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Theme = require("@config/Theme")

const useFade = require("@hooks/useFade")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")
const layoutProps = require("@utils/layoutProps")
const resolveProp = require("@utils/resolveProp")

const Label = require("@components/Label")
const VirtualList = require("@components/VirtualList")

const create = fluid.create

const ROW_HEIGHT = 20
const PADDING = 8
const TIME_WIDTH = 86
const COUNT_WIDTH = 40

export type Kind = "Output" | "Info" | "Warning" | "Error"

--[=[
	@interface Message
	@within LogView
	.Text string
	.Kind Kind
	.Time number?
	.Count number?

	`Kind` is "Output", "Info", "Warning" or "Error". `Time` is a Unix time, with
	its fraction. `Count` is how many times the message came in a row.
]=]
export type Message = { Text: string, Kind: Kind, Time: number?, Count: number? }

--[=[
	@interface Props
	@within LogView
	.Messages CommonProps.UsedAs<{ Message }>
	.Query CommonProps.UsedAs<string>?
	.Kinds CommonProps.UsedAs<{ [Kind]: boolean }>?
	.ShowTime CommonProps.UsedAs<boolean>?
	.EmptyText string?
	.Selected CommonProps.UsedAs<Message?>?
	.Activated ((message: Message, line: string) -> ())?
	.MenuRequested ((message: Message, point: Vector2, line: string) -> ())?
	.Theme Theme.Palette?

	Extends `CommonProps.CommonProps`. `Query` keeps the messages that contain it.
	`Kinds` hides the kinds set to `false`. A message with several lines takes as
	many rows, and all of them belong to it when clicked: `line` is the text of the
	row that was.
]=]
export type Props = CommonProps.CommonProps & {
	Messages: CommonProps.UsedAs<{ Message }>,
	Query: CommonProps.UsedAs<string>?,
	Kinds: CommonProps.UsedAs<{ [string]: boolean }>?,
	ShowTime: CommonProps.UsedAs<boolean>?,
	EmptyText: string?,
	Selected: CommonProps.UsedAs<Message?>?,
	Activated: ((message: Message, line: string) -> ())?,
	MenuRequested: ((message: Message, point: Vector2, line: string) -> ())?,
	Theme: Theme.Palette?,
}

type Line = { Message: Message, Text: string, First: boolean }

local function formatTime(time: number): string
	local date = os.date("*t", time // 1)
	return string.format("%02d:%02d:%02d.%03d", date.hour, date.min, date.sec, time % 1 * 1000 // 1)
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
	local hovered = fluid.source(nil :: Message?)

	local lines = fluid.derive(function()
		local result: { Line } = {}
		local search = string.lower(fluid.read(query) or "")
		local shownKinds = fluid.read(kinds) or {}

		for _, message: Message in fluid.read(messages) do
			if shownKinds[message.Kind] == false then
				continue
			end

			if search ~= "" and not string.find(string.lower(message.Text), search, 1, true) then
				continue
			end

			for index, text in string.split(message.Text, "\n") do
				if index == 1 or text ~= "" then
					table.insert(result, { Message = message, Text = text, First = index == 1 })
				end
			end
		end

		return result
	end)

	local function hasTime(): boolean
		return fluid.read(showTime) ~= false
	end

	local function Row(getLine: () -> Line?)
		local hovering, bindHover = useHover()

		local function getMessage(): Message?
			local line = getLine()
			return if line then line.Message else nil
		end

		local function getCount(): number
			local line = getLine()
			return if line and line.First then line.Message.Count or 1 else 1
		end

		local function isSelected(): boolean
			local message = getMessage()
			return message ~= nil and fluid.read(selected) == message
		end

		local selectedFade = useFade(isSelected, getMessage)
		local hoverFade = useFade(
			function()
				local message = getMessage()
				return message ~= nil and hovered() == message
			end,
			getMessage
		)

		local function getColor(): Color3
			local message = getMessage()
			local kind = if message then message.Kind else "Output"
			local current = palette()

			local color = if kind == "Error" then current.Error
				elseif kind == "Warning" then current.Warning
				elseif kind == "Info" then current.Selected
				else current.Text

			return color:Lerp(Color3.new(1, 1, 1), selectedFade())
		end

		local function getMutedColor(): Color3
			return palette().TextMuted:Lerp(Color3.new(1, 1, 1), selectedFade())
		end

		fluid.effect(function()
			local message = getMessage()
			local isHovering = hovering()

			fluid.untrack(function()
				if isHovering then
					hovered(message)
				elseif hovered() == message then
					hovered(nil)
				end
			end)
		end)

		return create("TextButton")({
			Name = "Line",
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = function()
				return palette().RowHover
			end,
			BackgroundTransparency = function()
				return 1 - hoverFade()
			end,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Text = "",
			AutoButtonColor = false,
			Activated = function()
				local line = getLine()
				if line and props.Activated then
					props.Activated(line.Message, line.Text)
				end
			end,
			MouseButton2Up = function(x: number, y: number)
				local line = getLine()
				if line and props.MenuRequested then
					props.MenuRequested(line.Message, Vector2.new(x, y), line.Text)
				end
			end,
			bindHover,
			create("Frame")({
				Name = "Selection",
				ZIndex = 0,
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = function()
					return palette().Accent
				end,
				BackgroundTransparency = function()
					return 1 - selectedFade()
				end,
				BorderSizePixel = 0,
			}),
			Label({
				Name = "Time",
				Position = UDim2.fromOffset(PADDING, 0),
				Size = UDim2.new(0, TIME_WIDTH, 1, 0),
				AutomaticSize = Enum.AutomaticSize.None,
				Font = Constants.MonoFont,
				TextSize = Constants.TextSize - 2,
				Text = function()
					local line = getLine()
					return if line and line.First and line.Message.Time then formatTime(line.Message.Time) else ""
				end,
				TextColor = getMutedColor,
				TextXAlignment = Enum.TextXAlignment.Left,
				Visible = hasTime,
				Theme = props.Theme,
			}),
			Label({
				Name = "Text",
				Position = function()
					return UDim2.fromOffset(PADDING + (if hasTime() then TIME_WIDTH else 0), 0)
				end,
				Size = function()
					local reserved = PADDING * 2
						+ (if hasTime() then TIME_WIDTH else 0)
						+ (if getCount() > 1 then COUNT_WIDTH else 0)

					return UDim2.new(1, -reserved, 1, 0)
				end,
				AutomaticSize = Enum.AutomaticSize.None,
				Text = function()
					local line = getLine()
					return if line then line.Text else ""
				end,
				TextColor = getColor,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = Enum.TextXAlignment.Left,
				Theme = props.Theme,
			}),
			Label({
				Name = "Count",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -PADDING, 0, 0),
				Size = UDim2.new(0, COUNT_WIDTH, 1, 0),
				AutomaticSize = Enum.AutomaticSize.None,
				Text = function()
					return `x{getCount()}`
				end,
				TextColor = getMutedColor,
				TextXAlignment = Enum.TextXAlignment.Right,
				Visible = function()
					return getCount() > 1
				end,
				Theme = props.Theme,
			}),
		})
	end

	return create("Frame")({
		layoutProps(props, "LogView", UDim2.fromScale(1, 1)),
		BackgroundTransparency = 1,
		VirtualList(
			{
				Items = lines,
				RowHeight = ROW_HEIGHT,
				StickToBottom = true,
				EmptyText = props.EmptyText or "No messages",
				Render = Row,
				Theme = props.Theme,
			} :: any
		),
	})
end

return LogView
