--[=[
	@class NavBar

	Navigation bar over a set of pages, with the open tab outlined. The tabs share
	the whole width.

	```luau
	local tab = fluid.source("Home")

	NavBar({
		Value = tab,
		Changed = tab,
		Tabs = {
			{ Value = "Home", Render = HomePage },
			{ Value = "Settings", Icon = "gear", Render = SettingsPage },
		},
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Cursor = require("@config/Cursor")
const Motion = require("@config/Motion")
const Theme = require("@config/Theme")

const useAnimation = require("@hooks/useAnimation")
const useCursor = require("@hooks/useCursor")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")
const usePress = require("@hooks/usePress")
const useTabStop = require("@hooks/useTabStop")
const childrenOf = require("@utils/childrenOf")
const corner = require("@utils/corner")
const forValues = require("@utils/forValues")
const getTextSize = require("@utils/getTextSize")
const layoutProps = require("@utils/layoutProps")
const resolveIcon = require("@utils/resolveIcon")
const resolveProp = require("@utils/resolveProp")

const Icon = require("@components/Icon")
const Label = require("@components/Label")
const LazyPage = require("@components/LazyPage")

const create = fluid.create

const BAR_HEIGHT = 38
const BAR_PADDING = 6
const TAB_HEIGHT = 26
const TAB_GAP = 6
const TAB_INSET = 8
const ICON_SIZE = 16
const ICON_GAP = 6
const MAX_TEXT = 140

--[=[
	@interface Tab
	@within NavBar
	.Value any
	.Text CommonProps.UsedAs<string>?
	.Icon resolveIcon.IconLike?
	.Render (() -> any)?

	`Text` defaults to `Value`, and is cut when it is too long. `Render` builds the page the first time its tab is
	opened; leave it out everywhere to use the bar on its own.
]=]
export type Tab = {
	Value: any,
	Text: CommonProps.UsedAs<string>?,
	Icon: resolveIcon.IconLike?,
	Render: (() -> any)?,
}

--[=[
	@interface Props
	@within NavBar
	.Tabs CommonProps.UsedAs<{ Tab }>
	.Value CommonProps.UsedAs<any>
	.Changed ((value: any) -> ())?
	.MenuRequested ((value: any, point: Vector2) -> ())?
	.Theme Theme.Palette?

	Fills its parent, or hugs the bar when no tab has a page. The tabs have the same
	width, or the one of their text when the window is too narrow for that, and the
	bar scrolls sideways when even that does not fit.

	The list of tabs can change. A `Tab` table that stays in it keeps its button and its
	page, so hand back the same ones. `MenuRequested` is a right click on a tab.
]=]
export type Props = CommonProps.CommonProps & {
	Tabs: CommonProps.UsedAs<{ Tab }>,
	Value: CommonProps.UsedAs<any>,
	Changed: ((value: any) -> ())?,
	MenuRequested: ((value: any, point: Vector2) -> ())?,
	Theme: Theme.Palette?,
}

type Layout = {
	Offsets: { number },
	Widths: { number },
	Texts: { number },
	Total: number,
}

--[=[
	@within NavBar

	@param props NavBar.Props
	@return Frame
]=]
local function NavBar(props: Props)
	local palette = usePalette(props.Theme)
	local value = resolveProp(props.Value)

	local tabs = resolveProp(props.Tabs) :: any
	local barWidth = fluid.source(0)

	local function getText(tab: Tab): string
		return fluid.read(tab.Text) or tostring(tab.Value)
	end

	local layout = fluid.derive(function(): Layout
		local list: { Tab } = fluid.read(tabs)
		local result: Layout = { Offsets = {}, Widths = {}, Texts = {}, Total = 0 }

		local naturals: { number } = {}
		local natural = 0
		local widest = 0

		for index, tab in list do
			local iconWidth = if tab.Icon then ICON_SIZE + ICON_GAP else 0

			result.Texts[index] = math.min(math.ceil(getTextSize(getText(tab)).X) + 1, MAX_TEXT)
			naturals[index] = result.Texts[index] + iconWidth + TAB_INSET * 2
			natural += naturals[index]
			widest = math.max(widest, naturals[index])
		end

		local gaps = math.max(#list - 1, 0) * TAB_GAP
		local room = math.max(barWidth() - BAR_PADDING * 2 - gaps, natural)
		local isEven = room / math.max(#list, 1) >= widest
		local start = 0

		for index in list do
			local last = start + (if isEven then room / #list else naturals[index] + (room - natural) / #list)
			local left, right = math.round(start), math.round(last)

			result.Offsets[index] = left + (index - 1) * TAB_GAP
			result.Widths[index] = right - left
			start = last
		end

		result.Total = math.round(start) + gaps

		return result
	end)

	local current = fluid.derive(function()
		local selected = fluid.read(value)
		for index, tab in fluid.read(tabs) do
			if tab.Value == selected then
				return index
			end
		end

		return 1
	end)

	local function TabButton(tab: Tab, getIndex: () -> number)
		local iconWidth = if tab.Icon then ICON_SIZE + ICON_GAP else 0
		local hovering, bindHover = useHover()
		local pressed, bindPress = usePress()
		local setCursor = useCursor()

		local function isCurrent(): boolean
			return current() == getIndex()
		end

		local function getTextWidth(): number
			return layout().Texts[getIndex()] or 0
		end

		local fill = useAnimation(function()
			return if pressed() then palette().SurfacePressed
				elseif hovering() then palette().SurfaceHover
				else palette().Surface
		end)

		local border = useAnimation(function()
			return if isCurrent() then palette().Selected else palette().Border
		end)

		local color = useAnimation(
			function()
				return if isCurrent() or hovering() then palette().Text else palette().TextMuted
			end,
			Motion.Smooth
		)

		fluid.effect(function()
			setCursor(if hovering() and not isCurrent() then Cursor.PointingHand else nil)
		end)

		return create("TextButton")({
			Name = tostring(tab.Value),
			Position = function()
				return UDim2.fromOffset(layout().Offsets[getIndex()] or 0, 0)
			end,
			Size = function()
				return UDim2.fromOffset(layout().Widths[getIndex()] or 0, TAB_HEIGHT)
			end,
			BackgroundColor3 = fill,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			Activated = function()
				if props.Changed and not isCurrent() then
					props.Changed(tab.Value)
				end
			end,
			MouseButton2Up = function(x: number, y: number)
				if props.MenuRequested then
					props.MenuRequested(tab.Value, Vector2.new(x, y))
				end
			end,
			bindHover,
			bindPress,
			corner(),
			create("UIStroke")({
				Color = border,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			}),
			if tab.Icon then Icon({
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(0, TAB_INSET + ICON_SIZE / 2, 0.5, 0),
					Icon = tab.Icon,
					IconSize = ICON_SIZE,
					Color = color,
					Theme = props.Theme,
				})
				else nil,
			Label({
				Name = "Text",
				Position = function()
					local centered = ((layout().Widths[getIndex()] or 0) - getTextWidth()) / 2
					return UDim2.fromOffset(math.max(centered, TAB_INSET + iconWidth), 0)
				end,
				Size = function()
					return UDim2.new(0, getTextWidth(), 1, 0)
				end,
				AutomaticSize = Enum.AutomaticSize.None,
				Text = function()
					return getText(tab)
				end,
				TextColor = color,
				TextTruncate = Enum.TextTruncate.AtEnd,
				Theme = props.Theme,
			}),
		})
	end

	local function Page(tab: Tab)
		return LazyPage({
			Name = tostring(tab.Value),
			Render = tab.Render :: () -> any,
			Shown = function()
				local list: { Tab } = fluid.read(tabs)
				return list[current()] == tab
			end,
		})
	end

	local function getPages(): { Tab }
		local pages: { Tab } = {}
		for _, tab in fluid.read(tabs) do
			if tab.Render then
				table.insert(pages, tab)
			end
		end

		return pages
	end

	local bar: ScrollingFrame? = nil

	local function step(direction: number)
		local list: { Tab } = fluid.read(tabs)
		local index = math.clamp(current() + direction, 1, #list)

		if index == current() or not props.Changed then
			return
		end

		props.Changed(list[index].Value)

		if bar then
			local left = layout().Offsets[index]
			local right = left + layout().Widths[index] + BAR_PADDING * 2
			local position = bar.CanvasPosition.X

			bar.CanvasPosition = Vector2.new(math.clamp(position, math.max(right - bar.AbsoluteSize.X, 0), left), 0)
		end
	end

	local hasPages = #fluid.untrack(getPages) > 0

	return create("Frame")({
		layoutProps(props, "NavBar", if hasPages then UDim2.fromScale(1, 1) else UDim2.new(1, 0, 0, BAR_HEIGHT)),
		BackgroundTransparency = 1,
		create("ScrollingFrame")({
			Name = "Bar",
			Size = UDim2.new(1, 0, 0, BAR_HEIGHT),
			CanvasSize = function()
				return UDim2.fromOffset(layout().Total + BAR_PADDING * 2, 0)
			end,
			BackgroundColor3 = function()
				return palette().Background
			end,
			BorderSizePixel = 0,
			Selectable = false,
			ScrollBarThickness = 0,
			ScrollingDirection = Enum.ScrollingDirection.X,
			ElasticBehavior = Enum.ElasticBehavior.WhenScrollable,
			ZIndex = 2,
			fluid.action(function(instance: Instance)
				bar = instance :: ScrollingFrame
			end),
			useTabStop({
				Holds = true,
				Keys = function(key)
					if key ~= Enum.KeyCode.Left and key ~= Enum.KeyCode.Right then
						return false
					end

					step(if key == Enum.KeyCode.Right then 1 else -1)

					return true
				end,
			}),
			fluid.changed(
				"AbsoluteSize",
				function(size: Vector2)
					barWidth(size.X)
				end
			),
			create("Frame")({
				Name = "Tabs",
				Position = UDim2.fromOffset(BAR_PADDING, BAR_PADDING),
				Size = function()
					return UDim2.fromOffset(layout().Total, TAB_HEIGHT)
				end,
				BackgroundTransparency = 1,
				forValues(tabs, TabButton),
			}),
		}),
		create("Frame")({
			Name = "Line",
			Position = UDim2.fromOffset(0, BAR_HEIGHT - 1),
			Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = function()
				return palette().Border
			end,
			BorderSizePixel = 0,
			ZIndex = 3,
		}),
		if hasPages then create("Frame")({
				Name = "Pages",
				Position = UDim2.fromOffset(0, BAR_HEIGHT),
				Size = UDim2.new(1, 0, 1, -BAR_HEIGHT),
				BackgroundTransparency = 1,
				ClipsDescendants = true,
				forValues(getPages, Page),
			})
			else nil,
		childrenOf(props),
	})
end

return NavBar
