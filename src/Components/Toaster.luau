--[=[
	@class Toaster

	Short messages that stack in the bottom right corner of the window and leave
	on their own. Resting the pointer on one keeps it there. Put a single
	`Toaster` in the window, and add messages with `useToasts`.

	```luau
	local toasts = useToasts()

	Background({
		Toaster({ Toasts = toasts }),
		Button({
			Text = "Export",
			Activated = function()
				toasts.Show({ Title = "Exported", Text = "12 modules", Kind = "Success" })
			end,
		}),
	})
	```
]=]

const fluid = require("@pkg/fluid")

const Constants = require("@config/Constants")
const Theme = require("@config/Theme")

const useFade = require("@hooks/useFade")
const useFrame = require("@hooks/useFrame")
const useOverlay = require("@hooks/useOverlay")
const usePalette = require("@hooks/usePalette")
const useToasts = require("@hooks/useToasts")
const forValues = require("@utils/forValues")

const Button = require("@components/Button")
const Icon = require("@components/Icon")
const IconButton = require("@components/IconButton")
const Label = require("@components/Label")
const Panel = require("@components/Panel")

const create = fluid.create

const WIDTH = 260
const EDGE = 12
const GAP = 8
const PADDING = 10
const ICON_SIZE = 16
const CLOSE_SIZE = 18
const SLIDE = 16
const DURATION = 4

const KINDS: { [useToasts.Kind]: { Icon: string, Color: string } } = {
	Info = { Icon = "circle-i", Color = "Selected" },
	Success = { Icon = "circle-check", Color = "Success" },
	Warning = { Icon = "triangle-exclamation", Color = "Warning" },
	Error = { Icon = "circle-x", Color = "Error" },
}

--[=[
	@interface Props
	@within Toaster
	.Toasts useToasts.Toasts
	.Width number?
	.Theme Theme.Palette?

	`Width` defaults to 260, and shrinks to fit a narrow window.
]=]
export type Props = {
	Toasts: useToasts.Toasts,
	Width: number?,
	Theme: Theme.Palette?,
}

--[=[
	@within Toaster

	@param props Toaster.Props
	@return Folder
]=]
local function Toaster(props: Props): Folder
	local palette = usePalette(props.Theme)
	local toasts = props.Toasts

	local function Toast(toast: useToasts.Toast, getWidth: () -> number)
		local options = toast.Options
		local kind = KINDS[options.Kind or "Info"]
		local remaining = options.Duration or DURATION
		local timed = remaining > 0

		local entered = fluid.source(false)
		local hovering = fluid.source(false)
		local size = fluid.source(Vector2.zero)

		local shown = useFade(function()
			return entered() and toast.Open()
		end)

		entered(true)

		local function dismiss()
			toasts.Dismiss(toast.Id)
		end

		useFrame(
			function()
				return timed and toast.Open() and not hovering()
			end,
			function(deltaTime)
				remaining -= deltaTime

				if remaining <= 0 then
					dismiss()
				end
			end
		)

		local function Body()
			return create("Frame")({
				Name = "Body",
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				Icon({
					Icon = kind.Icon,
					IconSize = ICON_SIZE,
					Color = function()
						return (palette() :: any)[kind.Color]
					end,
					Theme = props.Theme,
				}),
				create("Frame")({
					Name = "Message",
					Position = UDim2.fromOffset(ICON_SIZE + GAP, 0),
					Size = UDim2.new(1, -ICON_SIZE - CLOSE_SIZE - GAP * 2, 0, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					create("UIListLayout")({
						SortOrder = Enum.SortOrder.LayoutOrder,
						Padding = UDim.new(0, 2),
					}),
					if options.Title then Label({
							Name = "Title",
							LayoutOrder = 1,
							Size = UDim2.fromScale(1, 0),
							AutomaticSize = Enum.AutomaticSize.Y,
							Text = options.Title,
							FontWeight = Enum.FontWeight.SemiBold,
							TextWrapped = true,
							TextXAlignment = Enum.TextXAlignment.Left,
							Theme = props.Theme,
						})
						else nil,
					Label({
						Name = "Text",
						LayoutOrder = 2,
						Size = UDim2.fromScale(1, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						Text = options.Text,
						TextColor = if options.Title then "Muted" else "Title",
						TextWrapped = true,
						TextXAlignment = Enum.TextXAlignment.Left,
						Theme = props.Theme,
					}),
					if options.Action then create("Frame")({
							Name = "Action",
							LayoutOrder = 3,
							AutomaticSize = Enum.AutomaticSize.XY,
							BackgroundTransparency = 1,
							create("UIPadding")({ PaddingTop = UDim.new(0, Constants.Spacing - 2) }),
							Button({
								Text = options.Action.Text,
								Activated = function()
									options.Action.Activated()
									dismiss()
								end,
								Theme = props.Theme,
							}),
						})
						else nil,
				}),
				IconButton({
					Name = "Close",
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, 4, 0, -2),
					Size = UDim2.fromOffset(CLOSE_SIZE, CLOSE_SIZE),
					Icon = "x",
					IconSize = 12,
					Activated = dismiss,
					Theme = props.Theme,
				}),
			})
		end

		return create("Frame")({
			Name = "Toast",
			LayoutOrder = toast.Id,
			Size = function()
				return UDim2.new(1, 0, 0, (size().Y + GAP) * shown())
			end,
			BackgroundTransparency = 1,
			Panel({
				Alpha = shown,
				Position = function()
					return UDim2.fromOffset(SLIDE * (1 - shown()), 0)
				end,
				AnchorPoint = function()
					return Vector2.zero
				end,
				Width = getWidth,
				Padding = PADDING,
				Hovering = hovering,
				Measured = size,
				Theme = props.Theme,
				Render = Body,
			}),
		})
	end

	return useOverlay({
		Name = "Toasts",
		Covers = false,
		Open = function()
			return #toasts.Items() > 0
		end,
		Build = function(overlay)
			local function getWidth(): number
				return math.min(props.Width or WIDTH, math.max(overlay.Size().X - EDGE * 2, 0))
			end

			return {
				create("Frame")({
					Name = "Stack",
					AnchorPoint = Vector2.new(1, 1),
					Position = UDim2.new(1, -EDGE, 1, GAP - EDGE),
					Size = function()
						return UDim2.new(0, getWidth(), 1, 0)
					end,
					BackgroundTransparency = 1,
					create("UIListLayout")({
						SortOrder = Enum.SortOrder.LayoutOrder,
						VerticalAlignment = Enum.VerticalAlignment.Bottom,
					}),
					forValues(
						toasts.Items,
						function(toast)
							return Toast(toast, getWidth)
						end
					),
				}),
			}
		end,
	})
end

return Toaster
