--[=[
	@class Card

	Rounded, bordered themed surface used to group related content.
	`CardHeader`/`CardTitle`/`CardDescription`/`CardContent`/`CardFooter` are
	separate components that stack directly inside it; `Card` itself carries
	no padding since each of those already pads its own edges (mirrors
	shadcn's Card + sub-component split).

	```luau
	const Card = require("@components/Card")
	const CardHeader = require("@components/CardHeader")
	const CardTitle = require("@components/CardTitle")
	const CardContent = require("@components/CardContent")

	local card = Card({
		CardHeader({
			CardTitle({ Text = "Settings" }),
		}),
		CardContent({
			-- ...
		}),
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Theme = require("@config/Theme")

const usePalette = require("@hooks/usePalette")
const corner = require("@utils/corner")
const resolveProp = require("@utils/resolveProp")

const create = fluid.create

--[=[
	@interface Props
	@within Card
	.AutomaticSize CommonProps.UsedAs<Enum.AutomaticSize>?
	.Transparency CommonProps.UsedAs<number>?
	.Theme Theme.Palette?

	Extends `CommonProps.CommonProps`. `Size` defaults to full-width/
	auto-height (`UDim2.fromScale(1, 0)` with `AutomaticSize.Y`) rather than
	filling its parent like `Background` does - a card sizes to its content,
	not the screen. `Theme` forces a specific palette instead of reading the
	ambient Studio theme, same as `Background`/`Label`/`Button`/`Separator`.
]=]
export type Props = CommonProps.CommonProps & {
	AutomaticSize: CommonProps.UsedAs<Enum.AutomaticSize>?,
	Transparency: CommonProps.UsedAs<number>?,
	Theme: Theme.Palette?,
}

--[=[
	@within Card

	@param props Card.Props
	@return Frame
]=]
local function Card(props: Props)
	local palette = usePalette(props.Theme)

	local transparency = resolveProp(props.Transparency)
	return create("Frame")({
		Name = props.Name or "Card",
		Size = resolveProp(props.Size) or UDim2.fromScale(1, 0),
		Position = resolveProp(props.Position),
		AnchorPoint = resolveProp(props.AnchorPoint),
		LayoutOrder = resolveProp(props.LayoutOrder),
		Visible = resolveProp(props.Visible),
		ZIndex = resolveProp(props.ZIndex),
		AutomaticSize = resolveProp(props.AutomaticSize) or Enum.AutomaticSize.Y,
		BackgroundColor3 = function()
			return palette().Surface
		end,
		BackgroundTransparency = transparency or 0,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		create("UIStroke")({
			Color = function()
				return palette().Border
			end,
			Thickness = 1,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		}),
		corner(),
		create("UIListLayout")({
			SortOrder = Enum.SortOrder.LayoutOrder,
		}),
		table.unpack(props),
	})
end

return Card
