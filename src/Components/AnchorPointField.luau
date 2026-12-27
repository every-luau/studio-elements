--[=[
	@class AnchorPointField

	Field for an `AnchorPoint`: type the value, such as `0.1, 0.5`, or click the small
	picture of the point to choose it in an `AnchorPointPicker`.

	```luau
	AnchorPointField({
		Value = anchor,
		Changed = anchor,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Cursor = require("@config/Cursor")
const Icons = require("@config/Icons")
const Motion = require("@config/Motion")
const Theme = require("@config/Theme")

const useAnimation = require("@hooks/useAnimation")
const useCursor = require("@hooks/useCursor")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const corner = require("@utils/corner")
const resolveProp = require("@utils/resolveProp")

const AnchorPointPicker = require("@components/AnchorPointPicker")
const Popover = require("@components/Popover")
const VectorInput = require("@components/VectorInput")

const create = fluid.create

const GLYPH_SIZE = 12
const GLYPH_DOT = 4
const CARET_SIZE = 12
const POPUP_PADDING = 8
const POPUP_WIDTH = 160

--[=[
	@interface Props
	@within AnchorPointField
	.Value CommonProps.UsedAs<Vector2>
	.Step number?
	.Mixed CommonProps.UsedAs<boolean>?
	.Bare boolean?
	.Disabled CommonProps.UsedAs<boolean>?
	.Changed ((anchor: Vector2) -> ())?
	.PartsChanged ((change: (parts: { number }) -> { number }) -> ())?
	.Ref ((box: TextBox) -> ())?
	.Theme Theme.Palette?

	`Step` (defaults to 0.25) is what the point moves by when it is dragged. A typed
	value is kept as it is. `PartsChanged` replaces `Changed` for what is typed, as in
	`VectorInput`.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<Vector2>,
	Step: number?,
	Mixed: CommonProps.UsedAs<boolean>?,
	Bare: boolean?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Changed: ((anchor: Vector2) -> ())?,
	PartsChanged: ((change: (parts: { number }) -> { number }) -> ())?,
	Ref: ((box: TextBox) -> ())?,
	Theme: Theme.Palette?,
}

--[=[
	@within AnchorPointField

	@param props AnchorPointField.Props
	@return Frame
]=]
local function AnchorPointField(props: Props)
	local palette = usePalette(props.Theme)
	local value = resolveProp(props.Value) :: any
	local mixed = resolveProp(props.Mixed)
	local disabled = resolveProp(props.Disabled)
	local open = fluid.source(false)

	local function isMixed(): boolean
		return fluid.read(mixed) == true
	end

	local function getValue(): Vector2
		return fluid.read(value)
	end

	local function OpenButton(name: string, order: number, size: number, content: (hovering: () -> boolean) -> any)
		local hovering, bindHover = useHover()
		local setCursor = useCursor()

		fluid.effect(function()
			setCursor(if hovering() and fluid.read(disabled) ~= true then Cursor.PointingHand else nil)
		end)

		return create("TextButton")({
			Name = name,
			LayoutOrder = order,
			Size = UDim2.new(0, size, 1, 0),
			BackgroundTransparency = 1,
			Text = "",
			Activated = function()
				if fluid.read(disabled) ~= true then
					open(not open())
				end
			end,
			bindHover,
			content(hovering),
		})
	end

	local function Glyph()
		return create("Frame")({
			Name = "Glyph",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(GLYPH_SIZE, GLYPH_SIZE),
			BackgroundTransparency = 1,
			Visible = function()
				return not isMixed()
			end,
			corner(2),
			create("UIStroke")({
				Color = function()
					return palette().TextMuted
				end,
				BorderStrokePosition = Enum.BorderStrokePosition.Inner,
			}),
			create("Frame")({
				Name = "Dot",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = function()
					local anchor = getValue()
					return UDim2.fromScale(math.clamp(anchor.X, 0, 1), math.clamp(anchor.Y, 0, 1))
				end,
				Size = UDim2.fromOffset(GLYPH_DOT, GLYPH_DOT),
				BackgroundColor3 = function()
					return palette().Accent
				end,
				BorderSizePixel = 0,
				corner(1),
			}),
		})
	end

	local function Caret(hovering: () -> boolean)
		local flip = useAnimation(
			function()
				return if open() then 180 else 0
			end,
			Motion.Snappy
		)

		local color = useAnimation(function()
			return if open() then palette().Selected elseif hovering() then palette().Text else palette().TextMuted
		end)

		return create("ImageLabel")({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(CARET_SIZE, CARET_SIZE),
			BackgroundTransparency = 1,
			Image = Icons.CaretDown,
			ImageColor3 = color,
			Rotation = flip,
		})
	end

	return VectorInput(
		{
			Name = props.Name or "AnchorPointField",
			Size = props.Size,
			Position = props.Position,
			AnchorPoint = props.AnchorPoint,
			LayoutOrder = props.LayoutOrder,
			Visible = props.Visible,
			ZIndex = props.ZIndex,
			Value = value,
			Mixed = isMixed,
			Changed = props.Changed,
			PartsChanged = props.PartsChanged,
			Ref = props.Ref,
			Bare = props.Bare,
			Disabled = props.Disabled,
			Theme = props.Theme,
			Leading = OpenButton("Picture", 1, GLYPH_SIZE, Glyph),
			Trailing = OpenButton("Open", 3, CARET_SIZE, Caret),
			Popover({
				Name = "AnchorPointPopup",
				Open = open,
				Padding = POPUP_PADDING,
				Width = POPUP_WIDTH,
				Theme = props.Theme,
				Dismissed = function()
					open(false)
				end,
				Render = function()
					return
						AnchorPointPicker({
							LayoutOrder = 1,
							Size = UDim2.fromOffset(POPUP_WIDTH - POPUP_PADDING * 2, POPUP_WIDTH - POPUP_PADDING * 2),
							Value = value,
							Step = props.Step,
							Mixed = mixed,
							Changed = props.Changed,
							Theme = props.Theme,
						}),
						VectorInput(
							{
								LayoutOrder = 2,
								Value = value,
								Mixed = isMixed,
								Changed = props.Changed,
								Theme = props.Theme,
							} :: any
						)
				end,
			}),
			childrenOf(props),
		} :: any
	)
end

return AnchorPointField
