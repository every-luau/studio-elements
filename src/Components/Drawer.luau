--[=[
	@class Drawer

	Panel that comes up from the bottom of the window, as tall as its content.
	Drag its handle down, or click outside, to put it away. ScriptingPlus
	explains a setting in one, without darkening the page: set `Modal` to `false`
	for that.

	```luau
	Drawer({
		Open = explaining,
		Title = "Modules autocomplete",
		Modal = false,
		Dismissed = function()
			explaining(false)
		end,
		Render = function()
			return Label({ Text = "Suggests every module of the game." })
		end,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Cursor = require("@config/Cursor")
const Icons = require("@config/Icons")
const Motion = require("@config/Motion")
const Theme = require("@config/Theme")

const useAnimation = require("@hooks/useAnimation")
const useCursor = require("@hooks/useCursor")
const useDrag = require("@hooks/useDrag")
const useHover = require("@hooks/useHover")
const useOverlay = require("@hooks/useOverlay")
const usePalette = require("@hooks/usePalette")
const clickBlocker = require("@utils/clickBlocker")
const resolveIcon = require("@utils/resolveIcon")

const Backdrop = require("@components/Backdrop")
const Icon = require("@components/Icon")
const Label = require("@components/Label")

const create = fluid.create

const HANDLE_HEIGHT = 14
const GRIP_WIDTH = 36
const PADDING = 12
const BACKDROP_OPACITY = 0.72
const DISMISS_SHARE = 0.35
const RUBBER = 0.2
const BLEED = 40

--[=[
	@interface Props
	@within Drawer
	.Open () -> boolean
	.Dismissed () -> ()
	.Render () -> any
	.Title CommonProps.UsedAs<string>?
	.Icon resolveIcon.IconLike?
	.Modal boolean?
	.Theme Theme.Palette?

	Without `Modal` (defaults to `true`) the page stays bright and usable, and
	only the handle, the cross and Escape close the drawer.
]=]
export type Props = {
	Open: () -> boolean,
	Dismissed: () -> (),
	Render: () -> any,
	Title: CommonProps.UsedAs<string>?,
	Icon: resolveIcon.IconLike?,
	Modal: boolean?,
	Theme: Theme.Palette?,
}

--[=[
	@within Drawer

	@param props Drawer.Props
	@return Folder
]=]
local function Drawer(props: Props): Folder
	local palette = usePalette(props.Theme)
	local modal = props.Modal ~= false

	local function CloseButton()
		local hovering, bindHover = useHover()

		local color = useAnimation(function()
			return if hovering() then palette().Text else palette().TextMuted
		end)

		return create("ImageButton")({
			Name = "Close",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = UDim2.fromOffset(16, 16),
			BackgroundTransparency = 1,
			Image = Icons.Close,
			ImageColor3 = color,
			Activated = props.Dismissed,
			bindHover,
		})
	end

	return useOverlay({
		Name = "Drawer",
		Open = props.Open,
		Transition = Motion.Glide,
		Escape = props.Dismissed,
		Covers = modal,
		Build = function(overlay)
			local height = fluid.source(0)
			local pull = fluid.source(0)
			local startY = 0
			local hovering, bindHover = useHover()
			local setCursor = useCursor()

			local dragging, bindDrag = useDrag({
				Began = function(position)
					startY = position.Y
				end,
				Moved = function(position)
					local distance = position.Y - startY
					pull(if distance < 0 then distance * RUBBER else distance)
				end,
				Ended = function()
					if pull() > height() * DISMISS_SHARE then
						props.Dismissed()
					end

					pull(0)
				end,
			})

			local offset = useAnimation(
				function()
					return pull()
				end,
				function()
					return if dragging() then Motion.Follow else Motion.Snappy
				end
			)

			fluid.effect(function()
				setCursor(
					if dragging() then Cursor.ClosedHand elseif hovering() then Cursor.OpenHand else nil,
					dragging()
				)
			end)

			return {
				if modal then Backdrop({
						Alpha = overlay.Alpha,
						Opacity = BACKDROP_OPACITY,
						Activated = props.Dismissed,
					})
					else nil,
				create("Frame")({
					Name = "Panel",
					Active = true,
					Position = function()
						return UDim2.new(0, 0, 1, -height() * overlay.Alpha() + offset())
					end,
					Size = function()
						return UDim2.new(1, 0, 0, height() + BLEED)
					end,
					BackgroundColor3 = function()
						return palette().Surface
					end,
					BorderSizePixel = 0,
					ZIndex = 2,
					create("UIStroke")({
						Color = function()
							return palette().Border
						end,
					}),
					clickBlocker(),
					create("Frame")({
						Name = "Content",
						Size = UDim2.fromScale(1, 0),
						AutomaticSize = Enum.AutomaticSize.Y,
						BackgroundTransparency = 1,
						fluid.changed(
							"AbsoluteSize",
							function(size: Vector2)
								height(size.Y)
							end
						),
						create("UIListLayout")({
							SortOrder = Enum.SortOrder.LayoutOrder,
							Padding = UDim.new(0, Constants.Spacing),
						}),
						create("UIPadding")({
							PaddingLeft = UDim.new(0, PADDING),
							PaddingRight = UDim.new(0, PADDING),
							PaddingBottom = UDim.new(0, PADDING),
						}),
						create("Frame")({
							Name = "Handle",
							LayoutOrder = 1,
							Active = true,
							Size = UDim2.new(1, 0, 0, HANDLE_HEIGHT),
							BackgroundTransparency = 1,
							bindHover,
							bindDrag,
							create("Frame")({
								Name = "Grip",
								AnchorPoint = Vector2.new(0.5, 0.5),
								Position = UDim2.fromScale(0.5, 0.5),
								Size = UDim2.fromOffset(GRIP_WIDTH, 4),
								BackgroundColor3 = function()
									return if hovering() or dragging() then palette().ScrollbarThumbHover
										else palette().ScrollbarThumb
								end,
								BorderSizePixel = 0,
								create("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
							}),
						}),
						if props.Title then create("Frame")({
								Name = "Header",
								LayoutOrder = 2,
								Size = UDim2.new(1, 0, 0, 16),
								BackgroundTransparency = 1,
								if props.Icon then Icon({ Icon = props.Icon, Theme = props.Theme }) else nil,
								Label({
									Name = "Title",
									Position = UDim2.fromOffset(if props.Icon then 24 else 0, 0),
									Size = UDim2.new(1, -48, 1, 0),
									AutomaticSize = Enum.AutomaticSize.None,
									Text = props.Title,
									FontWeight = Enum.FontWeight.SemiBold,
									TextXAlignment = Enum.TextXAlignment.Left,
									Theme = props.Theme,
								}),
								CloseButton(),
							})
							else nil,
						create("Frame")({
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
						}),
					}),
				}),
			}
		end,
	})
end

return Drawer
