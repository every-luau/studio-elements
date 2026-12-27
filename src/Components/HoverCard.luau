--[=[
	@class HoverCard

	Rich preview shown when the pointer rests on whatever it is dropped in. The
	pointer can move into the card, which stays open meanwhile, so it may hold
	buttons.

	```luau
	Label({
		Text = "ReplicatedStorage",
		HoverCard({
			Title = "ReplicatedStorage",
			Description = "Replicated to every client.",
		}),
	})
	```
]=]

const fluid = require("@pkg/fluid")

const Constants = require("@config/Constants")
const Theme = require("@config/Theme")

const useHoverIntent = require("@hooks/useHoverIntent")
const useParent = require("@hooks/useParent")

const Label = require("@components/Label")
const Popover = require("@components/Popover")

const create = fluid.create

const OPEN_DELAY = 0.4
const CLOSE_DELAY = 0.18
const WIDTH = 240
const PADDING = 12

--[=[
	@interface Props
	@within HoverCard
	.Title string?
	.Description string?
	.Render (() -> any)?
	.Side Popover.Side?
	.Align Popover.Align?
	.Width number?
	.Delay number?
	.Theme Theme.Palette?

	`Render` builds anything to show under the title and description, the first
	time the card opens.
]=]
export type Props = {
	Title: string?,
	Description: string?,
	Render: (() -> any)?,
	Side: Popover.Side?,
	Align: Popover.Align?,
	Width: number?,
	Delay: number?,
	Theme: Theme.Palette?,
}

--[=[
	@within HoverCard

	@param props HoverCard.Props
	@return Folder
]=]
local function HoverCard(props: Props): Folder
	local inside = fluid.source(false)
	local parent, bindParent = useParent()
	local open = useHoverIntent(parent, props.Delay or OPEN_DELAY, CLOSE_DELAY, inside)

	return create("Folder")({
		Name = "HoverCard",
		bindParent,
		Popover({
			Name = "HoverCardPopup",
			Open = open,
			Side = props.Side or "Bottom",
			Align = props.Align or "Center",
			Width = props.Width or WIDTH,
			Padding = PADDING,
			Passive = true,
			Theme = props.Theme,
			Anchor = parent,
			Hovering = inside,
			Render = function()
				return {
					if props.Title then Label({
							LayoutOrder = 1,
							Text = props.Title,
							FontWeight = Enum.FontWeight.SemiBold,
							Theme = props.Theme,
						})
						else nil,
					if props.Description then Label({
							LayoutOrder = 2,
							Size = UDim2.fromScale(1, 0),
							AutomaticSize = Enum.AutomaticSize.Y,
							Text = props.Description,
							TextColor = "Muted",
							TextWrapped = true,
							TextXAlignment = Enum.TextXAlignment.Left,
							Theme = props.Theme,
						})
						else nil,
					if props.Render then create("Frame")({
							Name = "Body",
							LayoutOrder = 3,
							Size = UDim2.fromScale(1, 0),
							AutomaticSize = Enum.AutomaticSize.Y,
							BackgroundTransparency = 1,
							create("UIListLayout")({
								SortOrder = Enum.SortOrder.LayoutOrder,
								Padding = UDim.new(0, Constants.Spacing),
							}),
							props.Render(),
						})
						else nil,
				}
			end,
		}),
	})
end

return HoverCard
