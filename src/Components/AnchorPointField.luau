--[=[
	@class AnchorPointField

	Field for an `AnchorPoint`: a button that shows the value. It opens an
	`AnchorPointPicker` with the numbers under it, selected and ready to be typed over.

	```luau
	AnchorPointField({
		Value = anchor,
		Changed = anchor,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Theme = require("@config/Theme")

const useAutoFocus = require("@hooks/useAutoFocus")
const childrenOf = require("@utils/childrenOf")
const formatNumber = require("@utils/formatNumber")
const resolveProp = require("@utils/resolveProp")
const textFocus = require("@utils/textFocus")

const AnchorPointPicker = require("@components/AnchorPointPicker")
const FieldButton = require("@components/FieldButton")
const Popover = require("@components/Popover")
const VectorInput = require("@components/VectorInput")

const DECIMALS = 3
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
	.OpenRef ((open: (typed: string?) -> ()) -> ())?
	.Theme Theme.Palette?

	`Step` (defaults to 0.25) is what the point moves by when it is dragged. A typed
	value is kept as it is. `PartsChanged` replaces `Changed` for what is typed, as in
	`VectorInput`. `OpenRef` receives the function that opens it, with what is already
	typed in the numbers.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<Vector2>,
	Step: number?,
	Mixed: CommonProps.UsedAs<boolean>?,
	Bare: boolean?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Changed: ((anchor: Vector2) -> ())?,
	PartsChanged: ((change: (parts: { number }) -> { number }) -> ())?,
	OpenRef: ((open: (typed: string?) -> ()) -> ())?,
	Theme: Theme.Palette?,
}

--[=[
	@within AnchorPointField

	@param props AnchorPointField.Props
	@return TextButton
]=]
local function AnchorPointField(props: Props)
	local value = resolveProp(props.Value) :: any
	local mixed = resolveProp(props.Mixed)
	local open = fluid.source(false)
	local typed: string? = nil

	local function isMixed(): boolean
		return fluid.read(mixed) == true
	end

	local function getText(): string
		local anchor: Vector2 = fluid.read(value)
		return if isMixed() then "" else `{formatNumber(anchor.X, DECIMALS)}, {formatNumber(anchor.Y, DECIMALS)}`
	end

	local function Content()
		local textBox: TextBox? = nil

		useAutoFocus(
			open,
			function()
				return textBox
			end
		)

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
					PartsChanged = props.PartsChanged,
					Ref = function(box: TextBox)
						textBox = box

						fluid.cleanup(
							box.Focused:Connect(function()
								if typed then
									textFocus.open(box, typed)
									typed = nil
								end
							end)
						)

						fluid.cleanup(
							box.FocusLost:Connect(function(enterPressed: boolean)
								if enterPressed then
									open(false)
								end
							end)
						)
					end,
					Theme = props.Theme,
				} :: any
			)
	end

	if props.OpenRef then
		props.OpenRef(function(text)
			typed = text
			open(true)
		end)
	end

	return FieldButton(
		{
			Name = props.Name or "AnchorPointField",
			Size = props.Size,
			Position = props.Position,
			AnchorPoint = props.AnchorPoint,
			LayoutOrder = props.LayoutOrder,
			Visible = props.Visible,
			ZIndex = props.ZIndex,
			Open = open,
			Text = getText,
			Placeholder = Constants.MixedText,
			Bare = props.Bare,
			Disabled = props.Disabled,
			Theme = props.Theme,
			Activated = function()
				open(not open())
			end,
			Popover({
				Name = "AnchorPointPopup",
				Open = open,
				Padding = POPUP_PADDING,
				Width = POPUP_WIDTH,
				Theme = props.Theme,
				Dismissed = function()
					open(false)
				end,
				Render = Content,
			}),
			childrenOf(props),
		} :: any
	)
end

return AnchorPointField
