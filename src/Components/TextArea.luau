--[=[
	@class TextArea

	Text box with several lines, for a description, a note or a bit of code. It
	grows with its text, then scrolls.

	```luau
	local notes = fluid.source("")

	TextArea({
		Value = notes,
		Placeholder = "Release notes",
		MaxRows = 6,
		Changed = notes,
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
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const corner = require("@utils/corner")
const getTextSize = require("@utils/getTextSize")
const layoutProps = require("@utils/layoutProps")
const resolveProp = require("@utils/resolveProp")
const textFocus = require("@utils/textFocus")

const Label = require("@components/Label")

const create = fluid.create

const PADDING_X = 8
const PADDING_Y = 5
const BAR_SIZE = 4
const MIN_ROWS = 3
const MAX_ROWS = 8

--[=[
	@interface Props
	@within TextArea
	.Value CommonProps.UsedAs<string>?
	.Placeholder CommonProps.UsedAs<string>?
	.MinRows number?
	.MaxRows number?
	.Mono boolean?
	.Disabled CommonProps.UsedAs<boolean>?
	.Invalid CommonProps.UsedAs<boolean>?
	.Changed ((text: string) -> ())?
	.Committed ((text: string) -> ())?
	.FocusChanged ((focused: boolean) -> ())?
	.Ref ((box: TextBox) -> ())?
	.Theme Theme.Palette?

	The height follows the text from `MinRows` to `MaxRows` (defaults to 3 and 8),
	unless `Size` is set. `Changed` is called on every keystroke, and `Committed`
	when the box loses the focus, unless Escape took it away.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<string>?,
	Placeholder: CommonProps.UsedAs<string>?,
	MinRows: number?,
	MaxRows: number?,
	Mono: boolean?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Invalid: CommonProps.UsedAs<boolean>?,
	Changed: ((text: string) -> ())?,
	Committed: ((text: string) -> ())?,
	FocusChanged: ((focused: boolean) -> ())?,
	Ref: ((box: TextBox) -> ())?,
	Theme: Theme.Palette?,
}

--[=[
	@within TextArea

	@param props TextArea.Props
	@return Frame
]=]
local function TextArea(props: Props)
	local palette = usePalette(props.Theme)

	local value = resolveProp(props.Value)
	local placeholder = resolveProp(props.Placeholder)
	local disabled = resolveProp(props.Disabled)
	local invalid = resolveProp(props.Invalid)

	local hovering, bindHover = useHover()
	local setCursor = useCursor()
	local focused = fluid.source(false)
	local text = fluid.source("")
	local viewSize = fluid.source(Vector2.zero)
	local scroller: ScrollingFrame? = nil

	local font = if props.Mono then Constants.MonoFont else Constants.Font
	local textSize = if props.Mono then Constants.TextSize - 1 else Constants.TextSize
	local rowHeight = getTextSize("A", textSize, font).Y

	local function isDisabled(): boolean
		return fluid.read(disabled) == true
	end

	local function currentValue(): string
		return fluid.read(value) or ""
	end

	local function measure(content: string): number
		local width = math.max(viewSize().X - PADDING_X * 2, 1)
		local measured = if content == "" or string.sub(content, -1) == "\n" then `{content}A` else content

		return getTextSize(measured, textSize, font, Vector2.new(width, math.huge)).Y
	end

	local contentHeight = fluid.derive(function()
		return measure(text()) + PADDING_Y * 2
	end)

	local function getHeight(): UDim2
		local min = (props.MinRows or MIN_ROWS) * rowHeight + PADDING_Y * 2
		local max = (props.MaxRows or MAX_ROWS) * rowHeight + PADDING_Y * 2

		return UDim2.new(1, 0, 0, math.clamp(contentHeight(), min, math.max(min, max)))
	end

	local function getCanvasHeight(): number
		return math.max(contentHeight(), viewSize().Y)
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
		}
	)

	fluid.effect(function()
		setCursor(if not hovering() then nil elseif isDisabled() then Cursor.Forbidden else Cursor.IBeam)
	end)

	local function followCaret(box: TextBox)
		if not scroller or box.CursorPosition < 1 then
			return
		end

		local bottom = measure(string.sub(box.Text, 1, box.CursorPosition - 1)) + PADDING_Y * 2
		local top = bottom - rowHeight - PADDING_Y * 2
		local view = viewSize().Y
		local canvas = scroller.CanvasPosition.Y

		if top < canvas then
			scroller.CanvasPosition = Vector2.new(0, top)
		elseif bottom > canvas + view then
			scroller.CanvasPosition = Vector2.new(0, bottom - view)
		end
	end

	local bindBox = fluid.action(function(instance: Instance)
		local box = instance :: TextBox

		fluid.effect(function()
			local nextText = currentValue()
			if box.Text ~= nextText then
				box.Text = nextText
			end
		end)

		fluid.cleanup(
			box:GetPropertyChangedSignal("Text"):Connect(function()
				text(box.Text)
				textFocus.record(box)

				if props.Changed and box:IsFocused() and box.Text ~= currentValue() then
					props.Changed(box.Text)
				end
			end)
		)

		fluid.cleanup(
			box:GetPropertyChangedSignal("CursorPosition"):Connect(function()
				task.defer(followCaret, box)
			end)
		)

		fluid.cleanup(
			box.Focused:Connect(function()
				focused(true)
				textFocus.set(box, true)

				if props.FocusChanged then
					props.FocusChanged(true)
				end
			end)
		)

		fluid.cleanup(
			box.FocusLost:Connect(function(_enterPressed: boolean, cause: InputObject?)
				focused(false)
				textFocus.set(box, false)

				local cancelled = cause ~= nil and cause.KeyCode == Enum.KeyCode.Escape
				if props.Committed and not cancelled then
					props.Committed(box.Text)
				end

				if value ~= nil then
					box.Text = currentValue()
				end

				if props.FocusChanged then
					props.FocusChanged(false)
				end
			end)
		)

		text(currentValue())

		if props.Ref then
			props.Ref(box)
		end
	end)

	local padding = create("UIPadding")({
		PaddingLeft = UDim.new(0, PADDING_X),
		PaddingRight = UDim.new(0, PADDING_X),
		PaddingTop = UDim.new(0, PADDING_Y),
		PaddingBottom = UDim.new(0, PADDING_Y),
	})

	return create("Frame")({
		layoutProps(props, "TextArea", getHeight),
		BackgroundColor3 = style.Fill,
		BackgroundTransparency = style.FillTransparency,
		BorderSizePixel = 0,
		bindHover,
		corner(),
		create("UIStroke")({
			Color = style.Border,
			Transparency = style.BorderTransparency,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		create("ScrollingFrame")({
			Name = "Scroller",
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ScrollBarThickness = BAR_SIZE,
			ScrollBarImageColor3 = function()
				return palette().ScrollbarThumb
			end,
			CanvasSize = function()
				return UDim2.fromOffset(0, getCanvasHeight())
			end,
			fluid.changed("AbsoluteSize", viewSize),
			fluid.action(function(instance: Instance)
				scroller = instance :: ScrollingFrame
			end),
			create("Frame")({
				Name = "Page",
				Size = function()
					return UDim2.new(1, 0, 0, getCanvasHeight())
				end,
				BackgroundTransparency = 1,
				padding,
				Label({
					Name = "Placeholder",
					AutomaticSize = Enum.AutomaticSize.None,
					Size = UDim2.fromScale(1, 1),
					Visible = function()
						return text() == ""
					end,
					Text = function()
						return fluid.read(placeholder) or ""
					end,
					TextColor = "Muted",
					TextWrapped = true,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextYAlignment = Enum.TextYAlignment.Top,
					Theme = props.Theme,
				}),
				create("TextBox")({
					Name = "TextBox",
					Size = UDim2.fromScale(1, 1),
					BackgroundTransparency = 1,
					PlaceholderText = "",
					ClearTextOnFocus = false,
					MultiLine = true,
					TextWrapped = true,
					FontFace = Font.fromEnum(font),
					TextSize = textSize,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextYAlignment = Enum.TextYAlignment.Top,
					TextColor3 = function()
						return if isDisabled() then palette().TextMuted else palette().Text
					end,
					TextEditable = function()
						return not isDisabled()
					end,
					Active = function()
						return not isDisabled()
					end,
					bindBox,
				}),
			}),
		}),
		childrenOf(props),
	})
end

return TextArea
