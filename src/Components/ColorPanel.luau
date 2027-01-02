--[=[
	@class ColorPanel

	Color editor: a square for the saturation and the brightness, a bar for the
	hue, and a dropdown for how the numbers are written: RGB, Hex, HSV, HSL, or the 0
	to 1 of `Color3.new`. `ColorPicker` puts it in a popup.

	```luau
	ColorPanel({
		Value = color,
		Changed = color,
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
const useAutoFocus = require("@hooks/useAutoFocus")
const useCursor = require("@hooks/useCursor")
const useDrag = require("@hooks/useDrag")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const colorFormat = require("@utils/colorFormat")
const colorFormats = require("@utils/colorFormats")
const corner = require("@utils/corner")
const forValues = require("@utils/forValues")
const layoutProps = require("@utils/layoutProps")
const resolveProp = require("@utils/resolveProp")

const Dropdown = require("@components/Dropdown")
const Input = require("@components/Input")
const NumericInput = require("@components/NumericInput")

const create = fluid.create

const SQUARE_HEIGHT = 130
const HUE_HEIGHT = 10
const GAP = 10
const KNOB_SIZE = 12
const TOTAL_HEIGHT = SQUARE_HEIGHT + HUE_HEIGHT + Constants.ControlHeight * 2 + GAP * 2 + 6

const FAINT = 0.05
const HEX = "Hex"
const FORMATS = { "RGB", HEX, "HSV", "HSL", "Color3" }

const HUES = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromHSV(0, 1, 1)),
	ColorSequenceKeypoint.new(1 / 6, Color3.fromHSV(1 / 6, 1, 1)),
	ColorSequenceKeypoint.new(2 / 6, Color3.fromHSV(2 / 6, 1, 1)),
	ColorSequenceKeypoint.new(3 / 6, Color3.fromHSV(3 / 6, 1, 1)),
	ColorSequenceKeypoint.new(4 / 6, Color3.fromHSV(4 / 6, 1, 1)),
	ColorSequenceKeypoint.new(5 / 6, Color3.fromHSV(5 / 6, 1, 1)),
	ColorSequenceKeypoint.new(1, Color3.fromHSV(1, 1, 1)),
})

--[=[
	@interface Props
	@within ColorPanel
	.Value CommonProps.UsedAs<Color3>
	.Changed ((color: Color3) -> ())?
	.AutoFocus (() -> boolean)?
	.Theme Theme.Palette?

	`AutoFocus` selects the hex code when it turns true, ready to be replaced.

	The format picked last is kept for the next panel that opens.

	Keeps the hue and the saturation while the color passes through black or
	gray, where a `Color3` alone forgets them.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<Color3>,
	Changed: ((color: Color3) -> ())?,
	AutoFocus: (() -> boolean)?,
	Theme: Theme.Palette?,
}

type HSV = colorFormats.HSV

local function parseHex(text: string): Color3?
	local digits = string.gsub(text, "[#%s]", "")
	if #digits == 3 then
		digits = string.gsub(digits, "%x", "%0%0")
	end

	if #digits ~= 6 or string.find(digits, "%X") then
		return nil
	end

	return Color3.fromHex(digits)
end

local function isSameColor(a: Color3, b: Color3): boolean
	return a:ToHex() == b:ToHex()
end

--[=[
	@within ColorPanel

	@param props ColorPanel.Props
	@return Frame
]=]
local function ColorPanel(props: Props)
	local palette = usePalette(props.Theme)
	local value = resolveProp(props.Value)
	local hexBox: TextBox? = nil

	if props.AutoFocus then
		useAutoFocus(
			props.AutoFocus,
			function()
				return hexBox
			end
		)
	end

	local function getColor(): Color3
		return fluid.read(value) :: any
	end

	local function toHSV(color: Color3): HSV
		local h, s, v = color:ToHSV()
		return { H = h, S = s, V = v }
	end

	local hsv = fluid.source(toHSV(fluid.untrack(getColor)))

	fluid.effect(function()
		local color = getColor()
		local current = fluid.untrack(hsv)

		if not isSameColor(Color3.fromHSV(current.H, current.S, current.V), color) then
			hsv(toHSV(color))
		end
	end)

	local function setHSV(h: number, s: number, v: number)
		hsv({ H = h, S = s, V = v })

		if props.Changed then
			props.Changed(Color3.fromHSV(h, s, v))
		end
	end

	local function setColor(color: Color3)
		if props.Changed and not isSameColor(color, getColor()) then
			props.Changed(color)
		end
	end

	local function Knob(position: () -> UDim2, color: () -> Color3)
		return create("Frame")({
			Name = "Knob",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = position,
			Size = UDim2.fromOffset(KNOB_SIZE, KNOB_SIZE),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			ZIndex = 5,
			create("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
			create("UIStroke")({
				Color = Color3.new(1, 1, 1),
				Thickness = 2,
			}),
			create("UIShadow")({
				BlurRadius = UDim.new(0, 6),
				Transparency = 0.5,
			}),
		})
	end

	local function useArea(moved: (alpha: Vector2) -> ())
		local area: GuiObject? = nil
		local hovering, bindHover = useHover()
		local setCursor = useCursor()

		local dragging, bindDrag = useDrag({
			Moved = function(position)
				if area then
					local alpha = (position - area.AbsolutePosition) / area.AbsoluteSize
					moved(Vector2.new(math.clamp(alpha.X, 0, 1), math.clamp(alpha.Y, 0, 1)))
				end
			end,
		})

		fluid.effect(function()
			setCursor(if hovering() or dragging() then Cursor.Cross else nil, dragging())
		end)

		return
			dragging,
			{
				bindHover,
				bindDrag,
				fluid.action(function(instance: Instance)
					area = instance :: GuiObject
				end),
			}
	end

	local function follow(dragging: () -> boolean)
		return function(): Motion.Transition
			return if dragging() then Motion.Follow else Motion.Snappy
		end
	end

	local squareDragging, bindSquare = useArea(function(alpha)
		setHSV(hsv().H, alpha.X, 1 - alpha.Y)
	end)

	local hueDragging, bindHue = useArea(function(alpha)
		local current = hsv()
		setHSV(
			math.min(alpha.X, 0.999),
			if current.S < FAINT then 1 else current.S,
			if current.V < FAINT then 1 else current.V
		)
	end)

	local squarePosition = useAnimation(
		function()
			return Vector2.new(hsv().S, 1 - hsv().V)
		end,
		follow(squareDragging)
	)

	local huePosition = useAnimation(
		function()
			return hsv().H
		end,
		follow(hueDragging)
	)

	local function HexField()
		return Input(
			{
				Name = "Hex",
				Ref = function(box: TextBox)
					hexBox = box
				end,
				Mono = true,
				SelectOnFocus = true,
				Theme = props.Theme,
				Value = function()
					return `#{string.upper(getColor():ToHex())}`
				end,
				Validate = function(text: string)
					return parseHex(text) ~= nil
				end,
				Committed = function(text: string, enterPressed: boolean)
					local color = parseHex(text) :: Color3
					if enterPressed and props.Changed then
						props.Changed(color)
					else
						setColor(color)
					end
				end,
			} :: any
		)
	end

	local function Channel(format: colorFormats.Format, index: number)
		return NumericInput(
			{
				Name = format.Names[index],
				LayoutOrder = index,
				Size = UDim2.new(1 / 3, -4, 1, 0),
				Min = 0,
				Max = format.Max[index],
				Step = 1 / 10 ^ (if format.Decimals > 0 then 2 else 0),
				Decimals = format.Decimals,
				Theme = props.Theme,
				Value = function()
					return format.Read(hsv())[index]
				end,
				Changed = function(amount: number)
					local parts = format.Read(hsv())
					parts[index] = amount

					local nextHSV = format.Write(parts, hsv())
					setHSV(nextHSV.H, nextHSV.S, nextHSV.V)
				end,
			} :: any
		)
	end

	local function Fields(name: string)
		if name == HEX then
			return HexField()
		end

		local format = colorFormats[name]
		return { Channel(format, 1), Channel(format, 2), Channel(format, 3) }
	end

	return create("Frame")({
		layoutProps(props, "ColorPanel", UDim2.new(1, 0, 0, TOTAL_HEIGHT)),
		BackgroundTransparency = 1,
		create("Frame")({
			Name = "Square",
			Active = true,
			Size = UDim2.new(1, 0, 0, SQUARE_HEIGHT),
			BackgroundColor3 = function()
				return Color3.fromHSV(hsv().H, 1, 1)
			end,
			BorderSizePixel = 0,
			bindSquare,
			corner(),
			create("Frame")({
				Name = "White",
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.new(1, 1, 1),
				BorderSizePixel = 0,
				corner(),
				create("UIGradient")({ Transparency = NumberSequence.new(0, 1) }),
			}),
			create("Frame")({
				Name = "Black",
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = Color3.new(),
				BorderSizePixel = 0,
				ZIndex = 2,
				corner(),
				create("UIGradient")({ Transparency = NumberSequence.new(1, 0), Rotation = 90 }),
			}),
			Knob(
				function()
					return UDim2.fromScale(squarePosition().X, squarePosition().Y)
				end,
				getColor
			),
		}),
		create("Frame")({
			Name = "Hue",
			Active = true,
			Position = UDim2.fromOffset(0, SQUARE_HEIGHT + GAP),
			Size = UDim2.new(1, 0, 0, HUE_HEIGHT),
			BackgroundColor3 = Color3.new(1, 1, 1),
			BorderSizePixel = 0,
			bindHue,
			create("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
			create("UIGradient")({ Color = HUES }),
			Knob(
				function()
					return UDim2.fromScale(huePosition(), 0.5)
				end,
				function()
					return Color3.fromHSV(hsv().H, 1, 1)
				end
			),
		}),
		create("Frame")({
			Name = "FormatRow",
			Position = UDim2.fromOffset(0, SQUARE_HEIGHT + HUE_HEIGHT + GAP * 2),
			Size = UDim2.new(1, 0, 0, Constants.ControlHeight),
			BackgroundTransparency = 1,
			create("Frame")({
				Name = "Preview",
				Size = UDim2.fromOffset(Constants.ControlHeight, Constants.ControlHeight),
				BackgroundColor3 = getColor,
				BorderSizePixel = 0,
				corner(),
				create("UIStroke")({
					Color = function()
						return palette().Border
					end,
				}),
			}),
			Dropdown(
				{
					Name = "Format",
					Position = UDim2.fromOffset(Constants.ControlHeight + 6, 0),
					Size = UDim2.new(1, -Constants.ControlHeight - 6, 1, 0),
					Options = FORMATS,
					Value = colorFormat,
					Changed = colorFormat,
					Theme = props.Theme,
				} :: any
			),
		}),
		create("Frame")({
			Name = "Channels",
			Position = UDim2.fromOffset(0, SQUARE_HEIGHT + HUE_HEIGHT + GAP * 2 + Constants.ControlHeight + 6),
			Size = UDim2.new(1, 0, 0, Constants.ControlHeight),
			BackgroundTransparency = 1,
			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Horizontal,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 6),
			}),
			forValues(
				function()
					return { colorFormat() }
				end,
				Fields
			),
		}),
		childrenOf(props),
	})
end

return ColorPanel
