--[=[
	@class Combobox

	`Dropdown` with a search box on top of the list, for a long one. Typing folds
	away what does not match, and Enter picks the highlighted row.

	```luau
	Combobox({
		Value = service,
		Options = SERVICE_NAMES,
		Placeholder = "Pick a service",
		Changed = service,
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
const Popover = require("@components/Popover")
const SearchList = require("@components/SearchList")

const MIN_WIDTH = 160

--[=[
	@interface Props
	@within Combobox
	.Options CommonProps.UsedAs<{ normalizeOptions.OptionLike }>
	.Value CommonProps.UsedAs<any>
	.Placeholder CommonProps.UsedAs<string>?
	.SearchPlaceholder string?
	.EmptyText string?
	.Bare boolean?
	.MaxHeight number?
	.Width number?
	.Disabled CommonProps.UsedAs<boolean>?
	.Changed ((value: any) -> ())?
	.OpenRef ((open: (typed: string?) -> ()) -> ())?
	.Theme Theme.Palette?

	Same options as `Dropdown`. The search looks at the text, the description and
	the group, and every word typed has to be found. `OpenRef` receives the function that
	opens it, with what is already typed in the search.
]=]
export type Props = CommonProps.CommonProps & {
	Options: CommonProps.UsedAs<{ normalizeOptions.OptionLike }>,
	Value: CommonProps.UsedAs<any>,
	Placeholder: CommonProps.UsedAs<string>?,
	SearchPlaceholder: string?,
	EmptyText: string?,
	Bare: boolean?,
	MaxHeight: number?,
	Width: number?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Changed: ((value: any) -> ())?,
	OpenRef: ((open: (typed: string?) -> ()) -> ())?,
	Theme: Theme.Palette?,
}

--[=[
	@within Combobox

	@param props Combobox.Props
	@return TextButton
]=]
local function Combobox(props: Props)
	local options = resolveProp(props.Options) :: any
	local value = resolveProp(props.Value)
	local open = fluid.source(false)
	local typed = ""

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
		props.OpenRef(function(text)
			typed = text or ""
			open(true)
		end)
	end

	return FieldButton(
		{
			Name = props.Name or "Combobox",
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
				typed = ""
				open(not open())
			end,
			Popover({
				Name = "ComboboxPopup",
				Open = open,
				Fill = "Background",
				Width = props.Width or "Anchor",
				MinWidth = if props.Bare then MIN_WIDTH else nil,
				Spacing = 0,
				Theme = props.Theme,
				Dismissed = function()
					open(false)
				end,
				Render = function()
					return SearchList({
						Options = options,
						Value = value,
						Active = open,
						Typed = function()
							return typed
						end,
						Placeholder = props.SearchPlaceholder,
						EmptyText = props.EmptyText,
						MaxHeight = props.MaxHeight,
						Theme = props.Theme,
						Activated = function(option)
							open(false)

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

return Combobox
