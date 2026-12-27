--[=[
	@class Header

	A title, with the size and the colors of its level in both themes. It can hold a
	description, an icon, and buttons on its right.

	```luau
	Header({
		Text = "Export",
		Description = "Choose what goes in the file.",
		Icon = "gear",
		Trailing = IconButton({ Icon = "x", Activated = close }),
	})

	Header({ Level = 2, Text = "Format" })
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Theme = require("@config/Theme")

const childrenOf = require("@utils/childrenOf")
const layoutProps = require("@utils/layoutProps")
const resolveColorPreset = require("@utils/resolveColorPreset")
const resolveIcon = require("@utils/resolveIcon")

const Icon = require("@components/Icon")
const Label = require("@components/Label")
const Separator = require("@components/Separator")
const Text = require("@components/Text")

const create = fluid.create

const GAP = 8

type Style = {
	Size: number,
	Icon: number,
	Spacing: number,
	Weight: Enum.FontWeight,
	Description: Text.Variant,
	Line: boolean,
}

const STYLES: { Style } = {
	{
		Size = 26,
		Icon = 22,
		Spacing = 4,
		Weight = Enum.FontWeight.Bold,
		Description = "Lead",
		Line = true,
	},
	{
		Size = 19,
		Icon = 18,
		Spacing = 2,
		Weight = Enum.FontWeight.SemiBold,
		Description = "Muted",
		Line = false,
	},
	{
		Size = 15,
		Icon = 14,
		Spacing = 1,
		Weight = Enum.FontWeight.SemiBold,
		Description = "Caption",
		Line = false,
	},
}

--[=[
	@interface Props
	@within Header
	.Text CommonProps.UsedAs<string>
	.Description CommonProps.UsedAs<string>?
	.Level (1 | 2 | 3)?
	.Icon resolveIcon.IconLike?
	.Trailing any
	.Line boolean?
	.Color CommonProps.UsedAs<Color3 | resolveColorPreset.ColorPreset>?
	.Theme Theme.Palette?

	`Level` 1 (the default) is the title of a window, 2 the one of a part, and 3 the
	one of a group. `Line` draws a line under it, which level 1 has unless it is
	`false`.
]=]
export type Props = CommonProps.CommonProps & {
	Text: CommonProps.UsedAs<string>,
	Description: CommonProps.UsedAs<string>?,
	Level: number?,
	Icon: resolveIcon.IconLike?,
	Trailing: any,
	Line: boolean?,
	Color: CommonProps.UsedAs<Color3 | resolveColorPreset.ColorPreset>?,
	Theme: Theme.Palette?,
}

--[=[
	@within Header

	@param props Header.Props
	@return Frame
]=]
local function Header(props: Props)
	local style = STYLES[math.clamp(props.Level or 1, 1, #STYLES)]
	local line = if props.Line == nil then style.Line else props.Line

	return create("Frame")({
		layoutProps(props, "Header", UDim2.fromScale(1, 0)),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		create("UIListLayout")({
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, style.Spacing),
		}),
		create("Frame")({
			Name = "Title",
			LayoutOrder = 1,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Horizontal,
				SortOrder = Enum.SortOrder.LayoutOrder,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, GAP),
			}),
			if props.Icon then Icon({
					LayoutOrder = 1,
					Icon = props.Icon,
					IconSize = style.Icon,
					Color = props.Color or "Title",
					Theme = props.Theme,
				})
				else nil,
			Label(
				{
					Name = "Text",
					LayoutOrder = 2,
					AutomaticSize = Enum.AutomaticSize.Y,
					Text = props.Text,
					TextSize = style.Size,
					TextColor = props.Color or "Title",
					TextWrapped = true,
					TextXAlignment = Enum.TextXAlignment.Left,
					FontWeight = style.Weight,
					Theme = props.Theme,
					create("UIFlexItem")({ FlexMode = Enum.UIFlexMode.Fill }),
				} :: any
			),
			if props.Trailing then create("Frame")({
					Name = "Trailing",
					LayoutOrder = 3,
					AutomaticSize = Enum.AutomaticSize.XY,
					BackgroundTransparency = 1,
					create("UIListLayout")({
						FillDirection = Enum.FillDirection.Horizontal,
						SortOrder = Enum.SortOrder.LayoutOrder,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = UDim.new(0, GAP / 2),
					}),
					props.Trailing,
				})
				else nil,
		}),
		if props.Description then Text({
				Name = "Description",
				LayoutOrder = 2,
				Text = props.Description,
				Variant = style.Description,
				Theme = props.Theme,
			})
			else nil,
		if line then create("Frame")({
				Name = "Line",
				LayoutOrder = 3,
				Size = UDim2.new(1, 0, 0, GAP),
				BackgroundTransparency = 1,
				Separator(
					{
						AnchorPoint = Vector2.new(0, 1),
						Position = UDim2.fromScale(0, 1),
						Theme = props.Theme,
					} :: any
				),
			})
			else nil,
		childrenOf(props),
	})
end

return Header
