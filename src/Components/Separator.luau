--[=[
	@class Separator

	Thin themed divider line - horizontal (full width, fixed height) or
	vertical (full height, fixed width).

	```luau
	const Fluid = require("@pkg/fluid")
	const Separator = require("@components/Separator")

	local divider = Separator({})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Theme = require("@config/Theme")

const usePalette = require("@hooks/usePalette")
const resolveColorPreset = require("@utils/resolveColorPreset")
const resolveProp = require("@utils/resolveProp")

const create = fluid.create

export type Orientation = "Horizontal" | "Vertical"

--[=[
	@interface Props
	@within Separator
	.Orientation CommonProps.UsedAs<Orientation>?
	.Thickness CommonProps.UsedAs<number>?
	.Color CommonProps.UsedAs<Color3 | resolveColorPreset.ColorPreset>?
	.Transparency CommonProps.UsedAs<number>?
	.Theme Theme.Palette?

	Extends `CommonProps.CommonProps`. `Orientation` (defaults to
	"Horizontal") picks between a full-width fixed-height line and a
	full-height fixed-width one; `Thickness` (defaults to 1px) sets that
	fixed dimension. `Color` accepts a raw `Color3` or a
	`resolveColorPreset` name, defaulting to "Border" rather than
	`resolveColorPreset`'s own "Title" default - a divider isn't text.
	`Theme` forces a specific palette, same as `Background`/`Label`/`Button`.
]=]
export type Props = CommonProps.CommonProps & {
	Orientation: CommonProps.UsedAs<Orientation>?,
	Thickness: CommonProps.UsedAs<number>?,
	Color: CommonProps.UsedAs<Color3 | resolveColorPreset.ColorPreset>?,
	Transparency: CommonProps.UsedAs<number>?,
	Theme: Theme.Palette?,
}

--[=[
	@within Separator

	@param props Separator.Props
	@return Frame
]=]
local function Separator(props: Props)
	local palette = usePalette(props.Theme)

	local orientation = resolveProp(props.Orientation)
	local thickness = resolveProp(props.Thickness)
	local color = resolveProp(props.Color)
	local transparency = resolveProp(props.Transparency)
	local explicitSize = resolveProp(props.Size)

	return create("Frame")({
		Name = props.Name or "Separator",
		Size = explicitSize
			or function()
				local size = fluid.read(thickness) or 1
				return if fluid.read(orientation) == "Vertical" then UDim2.new(0, size, 1, 0)
					else UDim2.new(1, 0, 0, size)
			end,
		Position = resolveProp(props.Position),
		AnchorPoint = resolveProp(props.AnchorPoint),
		LayoutOrder = resolveProp(props.LayoutOrder),
		Visible = resolveProp(props.Visible),
		ZIndex = resolveProp(props.ZIndex),
		BackgroundColor3 = function()
			return resolveColorPreset(palette(), fluid.read(color) or "Border")
		end,
		BackgroundTransparency = transparency or 0,
		BorderSizePixel = 0,
		table.unpack(props),
	})
end

return Separator
