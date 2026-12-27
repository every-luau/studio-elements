--[=[
	@class DatePicker

	Date field that opens a `Calendar`.

	```luau
	DatePicker({
		Value = release,
		Placeholder = "Pick a date",
		Changed = release,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Theme = require("@config/Theme")

const childrenOf = require("@utils/childrenOf")
const resolveProp = require("@utils/resolveProp")

const Calendar = require("@components/Calendar")
const FieldButton = require("@components/FieldButton")
const Popover = require("@components/Popover")

const POPUP_PADDING = 8
const POPUP_WIDTH = 198

--[=[
	@interface Props
	@within DatePicker
	.Value CommonProps.UsedAs<Calendar.Date?>?
	.Placeholder CommonProps.UsedAs<string>?
	.Format ((date: Calendar.Date) -> string)?
	.Min Calendar.Date?
	.Max Calendar.Date?
	.Bare boolean?
	.Disabled CommonProps.UsedAs<boolean>?
	.Changed ((date: Calendar.Date) -> ())?
	.Theme Theme.Palette?

	Shows the date as `2026-12-24` unless `Format` says otherwise.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<Calendar.Date?>?,
	Placeholder: CommonProps.UsedAs<string>?,
	Format: ((date: Calendar.Date) -> string)?,
	Min: Calendar.Date?,
	Max: Calendar.Date?,
	Bare: boolean?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Changed: ((date: Calendar.Date) -> ())?,
	Theme: Theme.Palette?,
}

local function defaultFormat(date: Calendar.Date): string
	return string.format("%04d-%02d-%02d", date.Year, date.Month, date.Day)
end

--[=[
	@within DatePicker

	@param props DatePicker.Props
	@return TextButton
]=]
local function DatePicker(props: Props)
	local value = resolveProp(props.Value) :: any
	local open = fluid.source(false)
	local format = props.Format or defaultFormat

	return FieldButton(
		{
			Name = props.Name or "DatePicker",
			Size = props.Size,
			Position = props.Position,
			AnchorPoint = props.AnchorPoint,
			LayoutOrder = props.LayoutOrder,
			Visible = props.Visible,
			ZIndex = props.ZIndex,
			Open = open,
			Text = function()
				local date = fluid.read(value)
				return if date then format(date) else ""
			end,
			Placeholder = props.Placeholder or "none",
			Bare = props.Bare,
			Disabled = props.Disabled,
			Theme = props.Theme,
			Activated = function()
				open(not open())
			end,
			Popover({
				Name = "DatePickerPopup",
				Open = open,
				Padding = POPUP_PADDING,
				Width = "Anchor",
				MinWidth = POPUP_WIDTH,
				Theme = props.Theme,
				Dismissed = function()
					open(false)
				end,
				Render = function()
					return Calendar(
						{
							Value = value,
							Min = props.Min,
							Max = props.Max,
							Theme = props.Theme,
							Changed = function(date)
								open(false)

								if props.Changed then
									props.Changed(date)
								end
							end,
						} :: any
					)
				end,
			}),
			childrenOf(props),
		} :: any
	)
end

return DatePicker
