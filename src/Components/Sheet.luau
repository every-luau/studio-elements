--[=[
	@class Sheet

	Page that slides over the current one from a side, with a back arrow in its
	top bar. This is how ScriptingPlus goes from its menu to a page of settings.

	```luau
	Sheet({
		Open = editing,
		Title = "Custom Snippets",
		Dismissed = function()
			editing(false)
		end,
		Render = SnippetsPage,
	})
	```
]=]

const fluid = require("@pkg/fluid")

const Cursor = require("@config/Cursor")
const Icons = require("@config/Icons")
const Motion = require("@config/Motion")
const Theme = require("@config/Theme")

const useAnimation = require("@hooks/useAnimation")
const useCursor = require("@hooks/useCursor")
const useHover = require("@hooks/useHover")
const useOverlay = require("@hooks/useOverlay")
const usePalette = require("@hooks/usePalette")
const clickBlocker = require("@utils/clickBlocker")
const forValues = require("@utils/forValues")

const Backdrop = require("@components/Backdrop")
const Label = require("@components/Label")
const Separator = require("@components/Separator")

const create = fluid.create

const TOPBAR_HEIGHT = 26
const CHEVRON_SIZE = 20
const BACKDROP_OPACITY = 0.4

--[=[
	@interface Props
	@within Sheet
	.Open () -> boolean
	.Dismissed () -> ()
	.Render () -> any
	.Title CommonProps.UsedAs<string>?
	.Count (() -> string)?
	.Side ("Left" | "Right")?
	.Width number?
	.Theme Theme.Palette?

	Covers the whole window unless `Width`, in pixels, leaves some of the page
	visible; clicking there dismisses it, as do Escape and the arrow. `Count` is
	shown muted at the right of the top bar. `Render` runs again each time the page opens.
]=]
export type Props = {
	Open: () -> boolean,
	Dismissed: () -> (),
	Render: () -> any,
	Title: CommonProps.UsedAs<string>?,
	Count: (() -> string)?,
	Side: ("Left" | "Right")?,
	Width: number?,
	Theme: Theme.Palette?,
}

--[=[
	@within Sheet

	@param props Sheet.Props
	@return Folder
]=]
local function Sheet(props: Props): Folder
	local palette = usePalette(props.Theme)
	local fromLeft = props.Side == "Left"

	local function Topbar()
		local hovering, bindHover = useHover()
		local setCursor = useCursor()

		local fill = useAnimation(function()
			return if hovering() then palette().SurfaceHover else palette().Surface
		end)

		fluid.effect(function()
			setCursor(if hovering() then Cursor.PointingHand else nil)
		end)

		return create("TextButton")({
			Name = "Topbar",
			Size = UDim2.new(1, 0, 0, TOPBAR_HEIGHT),
			BackgroundColor3 = fill,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 2,
			Activated = props.Dismissed,
			bindHover,
			Separator(
				{
					AnchorPoint = Vector2.new(0, 1),
					Position = UDim2.fromScale(0, 1),
					Theme = props.Theme,
				} :: any
			),
			create("ImageLabel")({
				Name = "Back",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, 6, 0.5, 0),
				Size = UDim2.fromOffset(CHEVRON_SIZE, CHEVRON_SIZE),
				Rotation = if fromLeft then 0 else 180,
				BackgroundTransparency = 1,
				Image = Icons.ChevronRight,
				ImageColor3 = function()
					return palette().Text
				end,
			}),
			Label({
				Name = "Title",
				Position = UDim2.fromOffset(28, 0),
				Size = UDim2.new(1, -80, 1, 0),
				AutomaticSize = Enum.AutomaticSize.None,
				Text = props.Title or "",
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = Enum.TextXAlignment.Left,
				Theme = props.Theme,
			}),
			if props.Count then Label({
					Name = "Count",
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -10, 0, 0),
					Size = UDim2.fromScale(0, 1),
					AutomaticSize = Enum.AutomaticSize.X,
					Text = props.Count,
					TextColor = "Muted",
					Theme = props.Theme,
				})
				else nil,
		})
	end

	local visits = fluid.source({} :: { number })
	local count = 0

	fluid.effect(function()
		if props.Open() then
			count += 1
			visits({ count })
		end
	end)

	return useOverlay({
		Name = "Sheet",
		Open = props.Open,
		Transition = Motion.Glide,
		Escape = props.Dismissed,
		Build = function(overlay)
			return {
				Backdrop({ Alpha = overlay.Alpha, Opacity = BACKDROP_OPACITY, Activated = props.Dismissed }),
				create("Frame")({
					Name = "Page",
					Active = true,
					AnchorPoint = function()
						local alpha = overlay.Alpha()
						return Vector2.new(if fromLeft then 1 - alpha else alpha, 0)
					end,
					Position = UDim2.fromScale(if fromLeft then 0 else 1, 0),
					Size = function()
						local width = overlay.Size().X
						return UDim2.new(0, math.min(props.Width or width, width), 1, 0)
					end,
					BackgroundColor3 = function()
						return palette().Background
					end,
					BorderSizePixel = 0,
					ZIndex = 2,
					create("UIStroke")({
						Color = function()
							return palette().Border
						end,
					}),
					clickBlocker(),
					Topbar(),
					create("Frame")({
						Name = "Body",
						Position = UDim2.fromOffset(0, TOPBAR_HEIGHT),
						Size = UDim2.new(1, 0, 1, -TOPBAR_HEIGHT),
						BackgroundTransparency = 1,
						ClipsDescendants = true,
						forValues(
							visits,
							function()
								return create("Frame")({
									Name = "Content",
									Size = UDim2.fromScale(1, 1),
									BackgroundTransparency = 1,
									props.Render(),
								})
							end
						),
					}),
				}),
			}
		end,
	})
end

return Sheet
