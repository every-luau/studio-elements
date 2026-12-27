--[=[
	@class IconPicker

	Icon field: the icon and its name, which open an `IconGrid` with a search box
	and a button for the filled icons.

	```lua
	IconPicker({
		Value = icon,
		Changed = icon,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Icons = require("@config/Icons")
const Theme = require("@config/Theme")

const childrenOf = require("@utils/childrenOf")
const resolveProp = require("@utils/resolveProp")

const FieldButton = require("@components/FieldButton")
const Icon = require("@components/Icon")
const IconButton = require("@components/IconButton")
const IconGrid = require("@components/IconGrid")
const Input = require("@components/Input")
const Popover = require("@components/Popover")

const create = fluid.create

const POPUP_WIDTH = 252
const POPUP_PADDING = 8
const SEARCH_HEIGHT = 24
const GRID_HEIGHT = 224

--[=[
	@interface Props
	@within IconPicker
	.Value CommonProps.UsedAs<string?>
	.Placeholder CommonProps.UsedAs<string>?
	.Bare boolean?
	.Disabled CommonProps.UsedAs<boolean>?
	.Changed ((name: string) -> ())?
	.Theme Theme.Palette?

	Extends `CommonProps.CommonProps`. `Value` is a name for any `Icon` prop.
]=]
export type Props = CommonProps.CommonProps & {
	Value: CommonProps.UsedAs<string?>,
	Placeholder: CommonProps.UsedAs<string>?,
	Bare: boolean?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Changed: ((name: string) -> ())?,
	Theme: Theme.Palette?,
}

--[=[
	@within IconPicker

	@param props IconPicker.Props
	@return TextButton
]=]
local function IconPicker(props: Props)
	local value = resolveProp(props.Value) :: any
	local open = fluid.source(false)
	local query = fluid.source("")
	local filled = fluid.source(false)

	local function getName(): string
		return fluid.read(value) or ""
	end

	return FieldButton(
		{
			Name = props.Name or "IconPicker",
			Size = props.Size,
			Position = props.Position,
			AnchorPoint = props.AnchorPoint,
			LayoutOrder = props.LayoutOrder,
			Visible = props.Visible,
			ZIndex = props.ZIndex,
			Open = open,
			Text = getName,
			Placeholder = props.Placeholder or "none",
			Bare = props.Bare,
			Disabled = props.Disabled,
			Theme = props.Theme,
			Leading = Icon({
				LayoutOrder = 1,
				Icon = getName,
				Visible = function()
					return getName() ~= ""
				end,
				Theme = props.Theme,
			}),
			Activated = function()
				open(not open())
			end,
			Popover({
				Name = "IconPickerPopup",
				Open = open,
				Padding = POPUP_PADDING,
				Width = "Anchor",
				MinWidth = POPUP_WIDTH,
				Theme = props.Theme,
				Dismissed = function()
					open(false)
				end,
				Render = function()
					return {
						create("Frame")({
							Name = "Search",
							LayoutOrder = 1,
							Size = UDim2.new(1, 0, 0, SEARCH_HEIGHT),
							BackgroundTransparency = 1,
							Input(
								{
									Size = UDim2.new(1, -SEARCH_HEIGHT - 4, 1, 0),
									Icon = Icons.Search,
									Placeholder = "Search an icon...",
									Clearable = true,
									Value = query,
									Changed = query,
									Theme = props.Theme,
								} :: any
							),
							IconButton({
								AnchorPoint = Vector2.new(1, 0),
								Position = UDim2.fromScale(1, 0),
								Icon = "star-filled",
								Tooltip = "Filled icons",
								Selected = filled,
								Theme = props.Theme,
								Activated = function()
									filled(not filled())
								end,
							}),
						}),
						IconGrid({
							LayoutOrder = 2,
							Size = UDim2.new(1, 0, 0, GRID_HEIGHT),
							Value = value,
							Query = query,
							Filled = filled,
							Theme = props.Theme,
							Changed = function(name)
								open(false)

								if props.Changed then
									props.Changed(name)
								end
							end,
						}),
					}
				end,
			}),
			childrenOf(props),
		} :: any
	)
end

return IconPicker
