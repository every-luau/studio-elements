--[=[
	@class RadioGroup

	List of `RadioButton`s sharing one value.

	```luau
	RadioGroup({
		Value = quote,
		Options = {
			{ Value = "Double", Text = "Double quotes" },
			{ Value = "Single", Text = "Single quotes" },
		},
		Changed = quote,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Theme = require("@config/Theme")

const childrenOf = require("@utils/childrenOf")
const layoutProps = require("@utils/layoutProps")
const normalizeOptions = require("@utils/normalizeOptions")
const resolveProp = require("@utils/resolveProp")

const RadioButton = require("@components/RadioButton")

const create = fluid.create

--[=[
	@interface Props
	@within RadioGroup
	.Options { normalizeOptions.OptionLike }
	.Value CommonProps.UsedAs<any>
	.Orientation ("Horizontal" | "Vertical")?
	.Spacing number?
	.Disabled CommonProps.UsedAs<boolean>?
	.Changed ((value: any) -> ())?
	.Theme Theme.Palette?

	An option is a string, or a table with `Value`, `Text`, `Description` and
	`Disabled`.
]=]
export type Props = CommonProps.CommonProps & {
	Options: { normalizeOptions.OptionLike },
	Value: CommonProps.UsedAs<any>,
	Orientation: ("Horizontal" | "Vertical")?,
	Spacing: number?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Changed: ((value: any) -> ())?,
	Theme: Theme.Palette?,
}

--[=[
	@within RadioGroup

	@param props RadioGroup.Props
	@return Frame
]=]
local function RadioGroup(props: Props)
	local value = resolveProp(props.Value)
	local disabled = resolveProp(props.Disabled)
	local horizontal = props.Orientation == "Horizontal"

	local buttons = {}
	for index, option in normalizeOptions(props.Options) do
		table.insert(
			buttons,
			RadioButton({
				LayoutOrder = index,
				Text = option.Text,
				Description = option.Description,
				Theme = props.Theme,
				Disabled = function()
					return option.Disabled == true or fluid.read(disabled) == true
				end,
				Value = function()
					return fluid.read(value) == option.Value
				end,
				Activated = function()
					if props.Changed then
						props.Changed(option.Value)
					end
				end,
			})
		)
	end

	return create("Frame")({
		layoutProps(props, "RadioGroup"),
		AutomaticSize = if props.Size then Enum.AutomaticSize.None else Enum.AutomaticSize.XY,
		BackgroundTransparency = 1,
		create("UIListLayout")({
			FillDirection = if horizontal then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, props.Spacing or (if horizontal then 16 else 8)),
		}),
		buttons,
		childrenOf(props),
	})
end

return RadioGroup
