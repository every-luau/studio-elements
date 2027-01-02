--[=[
	@class SearchInput

	`Input` that suggests how to go on while you type, under the box. The arrows pick a
	suggestion, Tab or Enter writes it, and a search that needs none is left alone.

	```luau
	SearchInput({
		Value = search,
		Changed = search,
		Icon = "magnifying-glass",
		Suggest = function(text)
			return if text == "is:P" then { { Text = "Part", Result = "is:Part ", IsLikely = true } } else {}
		end,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const Constants = require("@config/Constants")

const usePalette = require("@hooks/usePalette")
const corner = require("@utils/corner")
const resolveIcon = require("@utils/resolveIcon")
const resolveProp = require("@utils/resolveProp")
const tabStops = require("@utils/tabStops")

const Icon = require("@components/Icon")
const Input = require("@components/Input")
const Label = require("@components/Label")
const Popover = require("@components/Popover")

const create = fluid.create

const ROWS = 8
const ROW_HEIGHT = 24
const PADDING = 4
const TEXT_INSET = 8
const ICON_SIZE = 16
const MIN_WIDTH = 220
const DETAIL_WIDTH = 0.5
const CLICK_TIME = 0.2

--[=[
	@interface Suggestion
	@within SearchInput
	.Text string
	.Result string
	.Detail string?
	.Icon resolveIcon.IconLike?
	.IsLikely boolean?

	`Result` is the whole text once it is picked. When the first one is `IsLikely`, it is
	picked from the start, so Enter writes it. Otherwise Enter commits what is typed.
]=]
export type Suggestion = {
	Text: string,
	Result: string,
	Detail: string?,
	Icon: resolveIcon.IconLike?,
	IsLikely: boolean?,
}

--[=[
	@interface Props
	@within SearchInput
	.Suggest (text: string) -> { Suggestion }

	Everything `Input` takes, but `Arrows` and `Tabbed`. It shows the first 8 suggestions.
]=]
export type Props = Input.Props & { Suggest: (text: string) -> { Suggestion } }

--[=[
	@within SearchInput

	@param props SearchInput.Props
	@return Frame
]=]
local function SearchInput(props: Props)
	local palette = usePalette(props.Theme)
	local value = resolveProp(props.Value)
	local textBox: TextBox? = nil

	local focused = fluid.source(false)
	local dismissed = fluid.source(false)
	local picked = fluid.source(0)

	local suggestions = fluid.derive(function(): { Suggestion }
		if not focused() or dismissed() then
			return {}
		end

		return props.Suggest(fluid.read(value) or "")
	end)

	local shown = fluid.source({} :: { Suggestion })

	fluid.effect(function()
		local list = suggestions()
		local first = list[1]
		if first then
			shown(list)
			picked(if first.IsLikely then 1 else 0)
		end
	end)

	local function isOpen(): boolean
		return #suggestions() > 0
	end

	local function getCount(): number
		return math.min(#shown(), ROWS)
	end

	local function write(suggestion: Suggestion)
		if props.Changed then
			props.Changed(suggestion.Result)
		end

		task.defer(function()
			local box = textBox
			if box and box.Parent then
				box:CaptureFocus()
				box.SelectionStart = -1
				box.CursorPosition = #box.Text
			end
		end)
	end

	local inputProps: any = table.clone(props)
	inputProps.Suggest = nil

	inputProps.Ref = function(box: TextBox)
		textBox = box

		if props.Ref then
			props.Ref(box)
		end
	end

	inputProps.Changed = function(text: string)
		dismissed(false)

		if props.Changed then
			props.Changed(text)
		end
	end

	inputProps.FocusChanged = function(isFocused: boolean)
		if isFocused then
			dismissed(false)
			focused(true)
		else
			task.delay(
				CLICK_TIME,
				function()
					if not textBox or not textBox:IsFocused() then
						focused(false)
					end
				end
			)
		end

		if props.FocusChanged then
			props.FocusChanged(isFocused)
		end
	end

	inputProps.Arrows = function(direction: number)
		local count = if fluid.untrack(isOpen) then fluid.untrack(getCount) else 0
		if count > 0 then
			picked((fluid.untrack(picked) + direction) % (count + 1))
		end
	end

	inputProps.Tabbed = function(direction: number)
		local suggestion = fluid.untrack(function()
			return suggestions()[picked()]
		end)

		if suggestion and direction > 0 then
			write(suggestion)
		elseif textBox then
			tabStops.leave(textBox, direction)
		end
	end

	inputProps.Committed = function(text: string, enterPressed: boolean)
		local suggestion = fluid.untrack(function()
			return suggestions()[picked()]
		end)

		if enterPressed and suggestion then
			write(suggestion)
			return
		end

		if enterPressed then
			dismissed(true)
		end

		if props.Committed then
			props.Committed(text, enterPressed)
		end
	end

	local function Row(index: number)
		local function getSuggestion(): Suggestion?
			return shown()[index]
		end

		local function hasIcon(): boolean
			local suggestion = getSuggestion()
			return suggestion ~= nil and suggestion.Icon ~= nil
		end

		local function getLeft(): number
			return TEXT_INSET + (if hasIcon() then ICON_SIZE + 6 else 0)
		end

		return create("TextButton")({
			Name = "Suggestion",
			Position = UDim2.fromOffset(PADDING, PADDING + (index - 1) * ROW_HEIGHT),
			Size = UDim2.new(1, -PADDING * 2, 0, ROW_HEIGHT),
			BackgroundColor3 = function()
				return palette().SurfaceHover
			end,
			BackgroundTransparency = function()
				return if picked() == index then 0 else 1
			end,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			Visible = function()
				return getSuggestion() ~= nil
			end,
			MouseMoved = function()
				picked(index)
			end,
			MouseButton1Down = function()
				local suggestion = fluid.untrack(getSuggestion)
				if suggestion and fluid.untrack(isOpen) then
					write(suggestion)
				end
			end,
			corner(),
			Icon(
				{
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, TEXT_INSET, 0.5, 0),
					IconSize = ICON_SIZE,
					Visible = hasIcon,
					Icon = function()
						local suggestion = getSuggestion()
						return if suggestion and suggestion.Icon then suggestion.Icon else "magnifying-glass"
					end,
					Theme = props.Theme,
				} :: any
			),
			Label(
				{
					Name = "Text",
					Position = function()
						return UDim2.fromOffset(getLeft(), 0)
					end,
					Size = function()
						local suggestion = getSuggestion()
						local room = if suggestion and suggestion.Detail then 1 - DETAIL_WIDTH else 1

						return UDim2.new(room, -getLeft(), 1, 0)
					end,
					AutomaticSize = Enum.AutomaticSize.None,
					Text = function()
						local suggestion = getSuggestion()
						return if suggestion then suggestion.Text else ""
					end,
					TextSize = Constants.TextSize,
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextXAlignment = Enum.TextXAlignment.Left,
					Theme = props.Theme,
				} :: any
			),
			Label(
				{
					Name = "Detail",
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -TEXT_INSET, 0, 0),
					Size = UDim2.new(DETAIL_WIDTH, -TEXT_INSET, 1, 0),
					AutomaticSize = Enum.AutomaticSize.None,
					Text = function()
						local suggestion = getSuggestion()
						return if suggestion then suggestion.Detail or "" else ""
					end,
					TextColor = "Muted",
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextXAlignment = Enum.TextXAlignment.Right,
					Theme = props.Theme,
				} :: any
			),
		})
	end

	table.insert(
		inputProps,
		Popover({
			Name = "Suggestions",
			Open = isOpen,
			Passive = true,
			Fill = "Background",
			Width = "Anchor",
			MinWidth = MIN_WIDTH,
			Spacing = 0,
			Theme = props.Theme,
			Render = function()
				local rows = {}
				for index = 1, ROWS do
					rows[index] = Row(index)
				end

				return create("Frame")({
					Name = "List",
					Size = function()
						return UDim2.new(1, 0, 0, getCount() * ROW_HEIGHT + PADDING * 2)
					end,
					BackgroundTransparency = 1,
					rows,
				})
			end,
		})
	)

	return Input(inputProps)
end

return SearchInput
