--[=[
	@class Tooltip

	Short hint shown when the pointer rests on whatever it is dropped in.

	```luau
	Button({
		Icon = Icons.Delete,
		Tooltip({ Text = "Delete the snippet" }),
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Theme = require("@config/Theme")

const useHoverIntent = require("@hooks/useHoverIntent")
const useParent = require("@hooks/useParent")
const getTextSize = require("@utils/getTextSize")
const resolveProp = require("@utils/resolveProp")

const Label = require("@components/Label")
const Popover = require("@components/Popover")

const create = fluid.create

const OPEN_DELAY = 0.35
const CLOSE_DELAY = 0.05
const MAX_WIDTH = 220

--[=[
	@interface Props
	@within Tooltip
	.Text CommonProps.UsedAs<string>
	.Shortcut string?
	.Side Popover.Side?
	.Delay number?
	.MaxWidth number?
	.Theme Theme.Palette?

	`Side` defaults to "Top" and flips when there is no room. A text wider than
	`MaxWidth` (defaults to 220) wraps. `Shortcut` is shown muted, after the text.
]=]
export type Props = {
	Text: CommonProps.UsedAs<string>,
	Shortcut: string?,
	Side: Popover.Side?,
	Delay: number?,
	MaxWidth: number?,
	Theme: Theme.Palette?,
}

--[=[
	@within Tooltip

	@param props Tooltip.Props
	@return Folder
]=]
local function Tooltip(props: Props): Folder
	local text = resolveProp(props.Text)
	local maxWidth = props.MaxWidth or MAX_WIDTH
	local parent, bindParent = useParent()
	local hovering = useHoverIntent(parent, props.Delay or OPEN_DELAY, CLOSE_DELAY)

	local function isOpen(): boolean
		return hovering() and (fluid.read(text) or "") ~= ""
	end

	return create("Folder")({
		Name = "Tooltip",
		bindParent,
		Popover({
			Name = "TooltipPopup",
			Open = isOpen,
			Side = props.Side or "Top",
			Align = "Center",
			Passive = true,
			Theme = props.Theme,
			Anchor = parent,
			Render = function()
				return create("Frame")({
					Name = "Body",
					BackgroundTransparency = 1,
					AutomaticSize = Enum.AutomaticSize.XY,
					create("UIPadding")({
						PaddingLeft = UDim.new(0, 8),
						PaddingRight = UDim.new(0, 8),
						PaddingTop = UDim.new(0, 4),
						PaddingBottom = UDim.new(0, 4),
					}),
					create("UIListLayout")({
						FillDirection = Enum.FillDirection.Horizontal,
						SortOrder = Enum.SortOrder.LayoutOrder,
						VerticalAlignment = Enum.VerticalAlignment.Center,
						Padding = UDim.new(0, Constants.Spacing),
					}),
					Label({
						LayoutOrder = 1,
						Text = text,
						TextWrapped = true,
						TextXAlignment = Enum.TextXAlignment.Left,
						AutomaticSize = Enum.AutomaticSize.Y,
						Size = function()
							local width = getTextSize(fluid.read(text) or "").X
							return UDim2.fromOffset(math.min(width + 1, maxWidth), 0)
						end,
						Theme = props.Theme,
					}),
					if props.Shortcut then Label({
							LayoutOrder = 2,
							Text = props.Shortcut,
							TextColor = "Muted",
							Theme = props.Theme,
						})
						else nil,
				})
			end,
		}),
	})
end

return Tooltip
