--[=[
	@class Dropdown

	Picks one value out of a short list, which opens under the field. See
	`Combobox` for a list long enough to need a search.

	```luau
	Dropdown({
		Value = quote,
		Options = { "Double", "Single" },
		Changed = quote,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Theme = require("@config/Theme")

const childrenOf = require("@utils/childrenOf")
const normalizeOptions = require("@utils/normalizeOptions")
const resolveProp = require("@utils/resolveProp")

const FieldButton = require("@components/FieldButton")
const OptionList = require("@components/OptionList")
const Popover = require("@components/Popover")

const MIN_WIDTH = 120

--[=[
	@interface Props
	@within Dropdown
	.Options CommonProps.UsedAs<{ normalizeOptions.OptionLike }>
	.Value CommonProps.UsedAs<any>
	.Placeholder CommonProps.UsedAs<string>?
	.Bare boolean?
	.MaxHeight number?
	.Width number?
	.Disabled CommonProps.UsedAs<boolean>?
	.Changed ((value: any) -> ())?
	.OpenChanged ((open: boolean) -> ())?
	.OpenRef ((open: () -> ()) -> ())?
	.Theme Theme.Palette?

	An option is a string, or a table with `Value`, `Text`, `Description`, `Icon`,
	`Group` and `Disabled`. The list is as wide as the field unless `Width` is
	set, and scrolls past `MaxHeight` (defaults to 200).

	`Bare` drops the fill and the border, for the value cell of a `Property`.
]=]
export type Props = CommonProps.CommonProps & {
	Options: CommonProps.UsedAs<{ normalizeOptions.OptionLike }>,
	Value: CommonProps.UsedAs<any>,
	Placeholder: CommonProps.UsedAs<string>?,
	Bare: boolean?,
	MaxHeight: number?,
	Width: number?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Changed: ((value: any) -> ())?,
	OpenChanged: ((open: boolean) -> ())?,
	OpenRef: ((open: () -> ()) -> ())?,
	Theme: Theme.Palette?,
}

--[=[
	@within Dropdown

	@param props Dropdown.Props
	@return TextButton
]=]
local function Dropdown(props: Props)
	local options = resolveProp(props.Options) :: any
	local value = resolveProp(props.Value)
	local open = fluid.source(false)

	local function setOpen(nextOpen: boolean)
		open(nextOpen)

		if props.OpenChanged then
			props.OpenChanged(nextOpen)
		end
	end

	local function getText(): string
		local current = fluid.read(value)
		for _, option in normalizeOptions(fluid.read(options)) do
			if option.Value == current then
				return option.Text
			end
		end

		return ""
	end

	if props.OpenRef then
		props.OpenRef(function()
			setOpen(true)
		end)
	end

	return FieldButton(
		{
			Name = props.Name or "Dropdown",
			Size = props.Size,
			Position = props.Position,
			AnchorPoint = props.AnchorPoint,
			LayoutOrder = props.LayoutOrder,
			Visible = props.Visible,
			ZIndex = props.ZIndex,
			Open = open,
			Text = getText,
			Placeholder = props.Placeholder or "none",
			Bare = props.Bare,
			Disabled = props.Disabled,
			Theme = props.Theme,
			Activated = function()
				setOpen(not open())
			end,
			Popover({
				Name = "DropdownPopup",
				Open = open,
				Fill = "Background",
				Width = props.Width or "Anchor",
				MinWidth = if props.Bare then MIN_WIDTH else nil,
				Theme = props.Theme,
				Dismissed = function()
					setOpen(false)
				end,
				Render = function()
					return OptionList({
						Options = options,
						Value = value,
						Active = open,
						MaxHeight = props.MaxHeight,
						Theme = props.Theme,
						Activated = function(option)
							setOpen(false)

							if props.Changed then
								props.Changed(option.Value)
							end
						end,
					})
				end,
			}),
			childrenOf(props),
		} :: any
	)
end

return Dropdown
