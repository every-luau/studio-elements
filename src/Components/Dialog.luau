--[=[
	@class Dialog

	Question or form in the middle of the window, over a darkened page.

	```luau
	Dialog({
		Open = confirming,
		Title = "Delete the snippet?",
		Description = "This cannot be undone.",
		Dismissed = function()
			confirming(false)
		end,
		Actions = {
			{ Text = "Cancel" },
			{ Text = "Delete", Variant = "Danger", Activated = deleteSnippet },
		},
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Theme = require("@config/Theme")

const useOverlay = require("@hooks/useOverlay")

const Backdrop = require("@components/Backdrop")
const Button = require("@components/Button")
const Label = require("@components/Label")
const Panel = require("@components/Panel")

const create = fluid.create

const WIDTH = 280
const MARGIN = 16
const PADDING = 12
const BACKDROP_OPACITY = 0.72

--[=[
	@interface Action
	@within Dialog
	.Text string
	.Variant Button.Variant?
	.Disabled any
	.KeepOpen boolean?
	.Activated (() -> ())?

	Clicking an action dismisses the dialog, unless `KeepOpen` is set.
]=]
export type Action = {
	Text: string,
	Variant: Button.Variant?,
	Disabled: any,
	KeepOpen: boolean?,
	Activated: (() -> ())?,
}

--[=[
	@interface Props
	@within Dialog
	.Open () -> boolean
	.Dismissed () -> ()
	.Title CommonProps.UsedAs<string>?
	.Description string?
	.Render (() -> any)?
	.Actions { Action }?
	.Width number?
	.Persistent boolean?
	.Theme Theme.Palette?

	Place it anywhere in the tree; it covers the closest `Background`. A
	`Persistent` dialog ignores Escape and clicks outside. `Render` builds
	anything between the description and the actions. `Width` (defaults to 280)
	shrinks to fit a narrow window.
]=]
export type Props = {
	Open: () -> boolean,
	Dismissed: () -> (),
	Title: CommonProps.UsedAs<string>?,
	Description: string?,
	Render: (() -> any)?,
	Actions: { Action }?,
	Width: number?,
	Persistent: boolean?,
	Theme: Theme.Palette?,
}

--[=[
	@within Dialog

	@param props Dialog.Props
	@return Folder
]=]
local function Dialog(props: Props): Folder
	local function dismiss()
		if not props.Persistent then
			props.Dismissed()
		end
	end

	local function Actions(actions: { Action })
		local buttons = {}
		for index, action in actions do
			table.insert(
				buttons,
				Button({
					LayoutOrder = index,
					Text = action.Text,
					Variant = action.Variant,
					Disabled = action.Disabled,
					Theme = props.Theme,
					Activated = function()
						if not action.KeepOpen then
							props.Dismissed()
						end

						if action.Activated then
							action.Activated()
						end
					end,
				})
			)
		end

		return create("Frame")({
			Name = "Actions",
			LayoutOrder = 4,
			Size = UDim2.fromScale(1, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Right,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, Constants.Spacing),
			}),
			buttons,
		})
	end

	return useOverlay({
		Name = "Dialog",
		Open = props.Open,
		Escape = dismiss,
		Build = function(overlay)
			return {
				Backdrop({ Alpha = overlay.Alpha, Opacity = BACKDROP_OPACITY, Activated = dismiss }),
				Panel({
					Alpha = overlay.Alpha,
					Padding = PADDING,
					Theme = props.Theme,
					AnchorPoint = function()
						return Vector2.new(0.5, 0.5)
					end,
					Position = function()
						return UDim2.fromScale(0.5, 0.5)
					end,
					Width = function()
						return math.max(math.min(props.Width or WIDTH, overlay.Size().X - MARGIN * 2), 0)
					end,
					Render = function()
						return {
							if props.Title then Label({
									Name = "Title",
									LayoutOrder = 1,
									Text = props.Title,
									TextSize = 16,
									FontWeight = Enum.FontWeight.SemiBold,
									Theme = props.Theme,
								})
								else nil,
							if props.Description then Label({
									Name = "Description",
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
							if props.Actions then Actions(props.Actions) else nil,
						}
					end,
				}),
			}
		end,
	})
end

return Dialog
