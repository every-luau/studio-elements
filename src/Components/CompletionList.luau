--[=[
	@class CompletionList

	The suggestions under the caret of `CodeEditor`. It only has the rows it can show,
	and fills them again when the list moves, so that each key stays instant.
]=]

const fluid = require("@pkg/fluid")

const Constants = require("@config/Constants")
const Theme = require("@config/Theme")

const usePalette = require("@hooks/usePalette")
const corner = require("@utils/corner")
const robloxApi = require("@utils/robloxApi")

const Label = require("@components/Label")

const create = fluid.create

const ROW_HEIGHT = 20
const ROWS = 8
const PADDING = 4
const GLYPH_WIDTH = 22
const TYPE_WIDTH = 0.4
const TEXT_SIZE = 13

const GLYPHS: { [string]: { Text: string, Color: string } } = {
	Class = { Text = "C", Color = "CodeBuiltin" },
	Enum = { Text = "E", Color = "CodeNumber" },
	Event = { Text = "!", Color = "Warning" },
	Function = { Text = "f", Color = "CodeFunction" },
	Keyword = { Text = "k", Color = "CodeKeyword" },
	Method = { Text = "m", Color = "CodeFunction" },
	Property = { Text = "p", Color = "CodeProperty" },
	Variable = { Text = "v", Color = "Text" },
}

--[=[
	@interface Props
	@within CompletionList
	.Items () -> { robloxApi.Member }
	.Highlighted () -> number
	.HighlightChanged (index: number) -> ()
	.Activated (index: number) -> ()
	.Theme Theme.Palette?
]=]
export type Props = {
	Items: () -> { robloxApi.Member },
	Highlighted: () -> number,
	HighlightChanged: (index: number) -> (),
	Activated: (index: number) -> (),
	Theme: Theme.Palette?,
}

--[=[
	@within CompletionList

	@param props CompletionList.Props
	@return Frame
]=]
local function CompletionList(props: Props)
	local palette = usePalette(props.Theme)
	local offset = fluid.source(0)

	local function getLimit(): number
		return math.max(#props.Items() - ROWS, 0)
	end

	fluid.effect(function()
		local index = props.Highlighted()
		local current = fluid.untrack(offset)

		offset(math.clamp(math.clamp(current, index - ROWS, index - 1), 0, getLimit()))
	end)

	local function Row(slot: number)
		local function getIndex(): number
			return offset() + slot
		end

		local function getItem(): robloxApi.Member?
			return props.Items()[getIndex()]
		end

		local function getGlyph(): { Text: string, Color: string }
			local item = getItem()
			return GLYPHS[if item then item.Kind else "Variable"]
		end

		return create("TextButton")({
			Name = "Suggestion",
			Position = UDim2.fromOffset(PADDING, PADDING + (slot - 1) * ROW_HEIGHT),
			Size = UDim2.new(1, -PADDING * 2, 0, ROW_HEIGHT),
			BackgroundColor3 = function()
				return palette().SurfaceHover
			end,
			BackgroundTransparency = function()
				return if getIndex() == props.Highlighted() then 0 else 1
			end,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			Visible = function()
				return getItem() ~= nil
			end,
			MouseMoved = function()
				if getIndex() ~= props.Highlighted() then
					props.HighlightChanged(getIndex())
				end
			end,
			MouseButton1Down = function()
				props.Activated(getIndex())
			end,
			corner(),
			Label(
				{
					Name = "Glyph",
					Size = UDim2.new(0, GLYPH_WIDTH, 1, 0),
					AutomaticSize = Enum.AutomaticSize.None,
					Text = function()
						return getGlyph().Text
					end,
					TextColor = function(): Color3
						return (palette() :: any)[getGlyph().Color]
					end,
					Font = Constants.MonoFont,
					FontWeight = Enum.FontWeight.Bold,
					TextSize = TEXT_SIZE - 1,
					TextXAlignment = Enum.TextXAlignment.Center,
					Theme = props.Theme,
				} :: any
			),
			Label(
				{
					Name = "Text",
					Position = UDim2.fromOffset(GLYPH_WIDTH, 0),
					Size = UDim2.new(1 - TYPE_WIDTH, -GLYPH_WIDTH, 1, 0),
					AutomaticSize = Enum.AutomaticSize.None,
					Text = function()
						local item = getItem()
						return if item then item.Name else ""
					end,
					Font = Constants.MonoFont,
					FontWeight = Enum.FontWeight.Regular,
					TextSize = TEXT_SIZE,
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextXAlignment = Enum.TextXAlignment.Left,
					Theme = props.Theme,
				} :: any
			),
			Label(
				{
					Name = "Type",
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -PADDING, 0, 0),
					Size = UDim2.new(TYPE_WIDTH, -PADDING * 2, 1, 0),
					AutomaticSize = Enum.AutomaticSize.None,
					Text = function()
						local item = getItem()
						return if item and item.Kind ~= "Class" then item.Type or "" else ""
					end,
					TextColor = "Muted",
					TextSize = TEXT_SIZE - 1,
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextXAlignment = Enum.TextXAlignment.Right,
					Theme = props.Theme,
				} :: any
			),
		})
	end

	local rows = {}
	for slot = 1, ROWS do
		table.insert(rows, Row(slot))
	end

	return create("Frame")({
		Name = "CompletionList",
		Size = function()
			return UDim2.new(1, 0, 0, math.min(#props.Items(), ROWS) * ROW_HEIGHT + PADDING * 2)
		end,
		BackgroundTransparency = 1,
		MouseWheelForward = function()
			offset(math.max(offset() - 1, 0))
		end,
		MouseWheelBackward = function()
			offset(math.min(offset() + 1, getLimit()))
		end,
		rows,
	})
end

return CompletionList
