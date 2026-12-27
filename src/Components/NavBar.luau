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
const childrenOf = require("@utils/childrenOf")
const corner = require("@utils/corner")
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

--[=[
	@interface Tab
	@within NavBar
	.Value any
	.Text string?
	.Icon resolveIcon.IconLike?
	.Render (() -> any)?

	`Text` defaults to `Value`. `Render` builds the page the first time its tab is
	opened; leave it out everywhere to use the bar on its own.
]=]
export type Tab = {
	Value: any,
	Text: string?,
	Icon: resolveIcon.IconLike?,
	Render: (() -> any)?,
}

--[=[
	@interface Props
	@within NavBar
	.Tabs { Tab }
	.Value CommonProps.UsedAs<any>
	.Changed ((value: any) -> ())?
	.Theme Theme.Palette?

	Fills its parent, or hugs the bar when no tab has a page. The tabs have the same
	width, or the one of their text when the window is too narrow for that, and the
	bar scrolls sideways when even that does not fit.
]=]
export type Props = CommonProps.CommonProps & {
	Tabs: { Tab },
	Value: CommonProps.UsedAs<any>,
	Changed: ((value: any) -> ())?,
	Theme: Theme.Palette?,
}

type Layout = { Offsets: { number }, Widths: { number }, Total: number }

--[=[
	@within NavBar

	@param props NavBar.Props
	@return Frame
]=]
local function NavBar(props: Props)
	local palette = usePalette(props.Theme)
	local value = resolveProp(props.Value)

	local barWidth = fluid.source(0)
	local textWidths: { number } = {}
	local naturals: { number } = {}
	local natural = 0
	local widest = 0
	local hasPages = false

	for index, tab in props.Tabs do
		local text = tab.Text or tostring(tab.Value)
		local iconWidth = if tab.Icon then ICON_SIZE + ICON_GAP else 0

		textWidths[index] = math.ceil(getTextSize(text).X) + 1
		naturals[index] = textWidths[index] + iconWidth + TAB_INSET * 2
		natural += naturals[index]
		widest = math.max(widest, naturals[index])
		hasPages = hasPages or tab.Render ~= nil
	end

	local gaps = math.max(#props.Tabs - 1, 0) * TAB_GAP

	local layout = fluid.derive(function(): Layout
		local result: Layout = { Offsets = {}, Widths = {}, Total = 0 }
		local room = math.max(barWidth() - BAR_PADDING * 2 - gaps, natural)
		local isEven = room / math.max(#props.Tabs, 1) >= widest
		local start = 0

		for index in props.Tabs do
			local last = start
				+ (if isEven then room / #props.Tabs else naturals[index] + (room - natural) / #props.Tabs)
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
		for index, tab in props.Tabs do
			if tab.Value == selected then
				return index
			end
		end

		return 1
	end)

	local function TabButton(index: number, tab: Tab)
		local iconWidth = if tab.Icon then ICON_SIZE + ICON_GAP else 0
		local hovering, bindHover = useHover()
		local pressed, bindPress = usePress()
		local setCursor = useCursor()

		local function isCurrent(): boolean
			return current() == index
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
			Name = tab.Text or tostring(tab.Value),
			Position = function()
				return UDim2.fromOffset(layout().Offsets[index], 0)
			end,
			Size = function()
				return UDim2.fromOffset(layout().Widths[index], TAB_HEIGHT)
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
					local centered = (layout().Widths[index] - textWidths[index]) / 2
					return UDim2.fromOffset(math.max(centered, TAB_INSET + iconWidth), 0)
				end,
				Size = UDim2.new(0, textWidths[index], 1, 0),
				AutomaticSize = Enum.AutomaticSize.None,
				Text = tab.Text or tostring(tab.Value),
				TextColor = color,
				Theme = props.Theme,
			}),
		})
	end

	local function Page(index: number, tab: Tab)
		return LazyPage({
			Name = tab.Text or tostring(tab.Value),
			Render = tab.Render :: () -> any,
			Shown = function()
				return current() == index
			end,
		})
	end

	local buttons = {}
	local pages = {}

	for index, tab in props.Tabs do
		table.insert(buttons, TabButton(index, tab))

		if tab.Render then
			table.insert(pages, Page(index, tab))
		end
	end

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
				buttons,
			}),
		}),
		if hasPages then create("Frame")({
				Name = "Pages",
				Position = UDim2.fromOffset(0, BAR_HEIGHT),
				Size = UDim2.new(1, 0, 1, -BAR_HEIGHT),
				BackgroundTransparency = 1,
				ClipsDescendants = true,
				pages,
			})
			else nil,
		childrenOf(props),
	})
end

return NavBar
