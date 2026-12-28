--[=[
	@class MenuList

	The rows inside `ContextMenu`: icons, shortcuts, a line between the groups, and rows
	that open a list of their own beside them.
]=]

const fluid = require("@pkg/fluid")

const Cursor = require("@config/Cursor")
const Theme = require("@config/Theme")

const useCursor = require("@hooks/useCursor")
const useFade = require("@hooks/useFade")
const usePalette = require("@hooks/usePalette")
const corner = require("@utils/corner")
const forValues = require("@utils/forValues")
const getTextSize = require("@utils/getTextSize")
const normalizeOptions = require("@utils/normalizeOptions")
const overlayStack = require("@utils/overlayStack")

const Icon = require("@components/Icon")
const Label = require("@components/Label")
const Popover = require("@components/Popover")

const create = fluid.create

const ROW_HEIGHT = 24
const LINE_HEIGHT = 9
const PADDING = 4
const TEXT_INSET = 8
const ICON_SIZE = 16
const ARROW_SIZE = 14
const OPEN_DELAY = 0.12
const CLOSE_DELAY = 0.22
const DISABLED_OPACITY = 0.4
const SUBMENU_WIDTH = 170
const SUBMENU_OFFSET = -PADDING

type Option = normalizeOptions.Option

type Entry = { Option: Option, Y: number, HasLine: boolean }

--[=[
	@interface Props
	@within MenuList
	.Options () -> { normalizeOptions.Option }
	.Shown () -> boolean
	.Active () -> boolean
	.Activated (option: normalizeOptions.Option) -> ()
	.MaxHeight () -> number
	.Entered (() -> ())?
	.Left (() -> ())?
	.Theme Theme.Palette?

	`Shown` tells whether the list is on screen, and `Active` whether the keys are for it
	and not for the list it opened. `Entered` is called when the pointer moves over it,
	and `Left` when the keyboard goes back to the list before.
]=]
export type Props = {
	Options: () -> { Option },
	Shown: () -> boolean,
	Active: () -> boolean,
	Activated: (option: Option) -> (),
	MaxHeight: () -> number,
	Entered: (() -> ())?,
	Left: (() -> ())?,
	Theme: Theme.Palette?,
}

--[=[
	@within MenuList

	@param props MenuList.Props
	@return ScrollingFrame
]=]
local function MenuList(props: Props): any
	local palette = usePalette(props.Theme)

	local highlighted = fluid.source(nil :: Option?)
	local opened = fluid.source(nil :: Option?)
	local entered = fluid.source(false)
	local scroller: ScrollingFrame? = nil

	local entries = fluid.derive(function(): { Entry }
		local list: { Entry } = {}
		local y = PADDING
		local group: string? = nil

		for index, option in props.Options() do
			local hasLine = index > 1 and option.Group ~= group
			if hasLine then
				y += LINE_HEIGHT
			end

			table.insert(list, { Option = option, Y = y, HasLine = hasLine })
			group = option.Group
			y += ROW_HEIGHT
		end

		return list
	end)

	local hasIcons = fluid.derive(function()
		for _, entry in entries() do
			if entry.Option.Icon then
				return true
			end
		end

		return false
	end)

	local function getTotal(): number
		local last = entries()[#entries()]
		return if last then last.Y + ROW_HEIGHT + PADDING else PADDING * 2
	end

	local function enter()
		task.defer(entered, true)
	end

	local function submit(option: Option)
		if option.Disabled then
			return
		end

		if option.Options then
			opened(option)
			return
		end

		props.Activated(option)
	end

	local function move(direction: number)
		local list = entries()
		local index = if direction > 0 then 0 else #list + 1

		for position, entry in list do
			if entry.Option == highlighted() then
				index = position
			end
		end

		for _ = 1, #list do
			index = (index - 1 + direction) % #list + 1
			if not list[index].Option.Disabled then
				break
			end
		end

		local entry = list[index]
		if not entry or entry.Option.Disabled then
			return
		end

		highlighted(entry.Option)

		if scroller then
			local top = scroller.CanvasPosition.Y
			local lowest = entry.Y + ROW_HEIGHT + PADDING - scroller.AbsoluteWindowSize.Y
			scroller.CanvasPosition = Vector2.new(
				0,
				math.clamp(top, math.max(lowest, 0), math.max(entry.Y - PADDING, 0))
			)
		end
	end

	fluid.cleanup(
		overlayStack.listen(function(key: Enum.KeyCode)
			if not props.Active() or entered() then
				return
			end

			local option = highlighted()
			if key == Enum.KeyCode.Down then
				move(1)
			elseif key == Enum.KeyCode.Up then
				move(-1)
			elseif key == Enum.KeyCode.Left and props.Left then
				props.Left()
			elseif option and (key == Enum.KeyCode.Return or (key == Enum.KeyCode.Right and option.Options)) then
				submit(option)

				if option.Options and not option.Disabled then
					enter()
				end
			end
		end)
	)

	fluid.effect(function()
		if not props.Shown() then
			highlighted(nil)
			opened(nil)
			entered(false)
		end
	end)

	fluid.effect(function()
		if props.Left and props.Active() and fluid.untrack(highlighted) == nil then
			fluid.untrack(function()
				move(1)
			end)
		end
	end)

	fluid.effect(function()
		local option = highlighted()
		local wanted = if option and option.Options and not option.Disabled then option else nil

		if fluid.untrack(opened) == wanted then
			return
		end

		local waiting = task.delay(
			if wanted then OPEN_DELAY else CLOSE_DELAY,
			function()
				opened(wanted)
			end
		)

		fluid.cleanup(function()
			if coroutine.status(waiting) == "suspended" then
				task.cancel(waiting)
			end
		end)
	end)

	local function Submenu(option: Option, getRow: () -> GuiObject?)
		local function isOpen(): boolean
			return props.Shown() and opened() == option
		end

		return Popover(
			{
				Name = "Submenu",
				Open = isOpen,
				Anchor = getRow,
				Side = "Right",
				Offset = SUBMENU_OFFSET,
				Overlaps = true,
				Passive = true,
				Fill = "Background",
				Width = SUBMENU_WIDTH,
				Theme = props.Theme,
				Render = function(getBounds: () -> Vector2)
					return MenuList({
						Options = function()
							local options = option.Options :: any
							return normalizeOptions(if type(options) == "function" then options() else options)
						end,
						Shown = isOpen,
						Active = function()
							return isOpen() and entered()
						end,
						Activated = props.Activated,
						MaxHeight = function()
							return getBounds().Y - PADDING * 2
						end,
						Entered = function()
							highlighted(option)
							entered(true)

							if props.Entered then
								props.Entered()
							end
						end,
						Left = function()
							task.defer(entered, false)
						end,
						Theme = props.Theme,
					})
				end,
			} :: any
		)
	end

	local function Row(entry: Entry)
		local option = entry.Option
		local opacity = if option.Disabled then DISABLED_OPACITY else 1
		local row: GuiObject? = nil
		local over = fluid.source(false)
		local setCursor = useCursor()

		local function isLit(): boolean
			return highlighted() == option and not option.Disabled
		end

		local function getLeft(): number
			return TEXT_INSET + (if hasIcons() then ICON_SIZE + 8 else 0)
		end

		local highlight = useFade(isLit)

		fluid.effect(function()
			setCursor(if option.Disabled and over() and props.Shown() then Cursor.Forbidden else nil)
		end)

		local right = if option.Options then ARROW_SIZE
			elseif option.Shortcut then getTextSize(option.Shortcut).X + 8
			else 0

		return create("TextButton")({
			Name = option.Text,
			Position = UDim2.fromOffset(PADDING, entry.Y),
			Size = UDim2.new(1, -PADDING * 2, 0, ROW_HEIGHT),
			BackgroundColor3 = function()
				return palette().SurfaceHover
			end,
			BackgroundTransparency = function()
				return 1 - highlight()
			end,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			MouseMoved = function()
				highlighted(option)
				entered(false)

				if props.Entered then
					props.Entered()
				end
			end,
			MouseEnter = function()
				over(true)
			end,
			MouseLeave = function()
				over(false)
			end,
			Activated = function()
				submit(option)
			end,
			corner(),
			fluid.action(function(instance: Instance)
				row = instance :: GuiObject
			end),
			if entry.HasLine then create("Frame")({
					Name = "Line",
					Position = UDim2.fromOffset(-PADDING, -(LINE_HEIGHT + 1) / 2),
					Size = UDim2.new(1, PADDING * 2, 0, 1),
					BackgroundColor3 = function()
						return palette().Border
					end,
					BorderSizePixel = 0,
				})
				else nil,
			if option.Icon then Icon({
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, TEXT_INSET, 0.5, 0),
					Icon = option.Icon,
					IconSize = ICON_SIZE,
					Color = function()
						return if isLit() then palette().Text else palette().TextMuted
					end,
					Transparency = 1 - opacity,
					Theme = props.Theme,
				})
				else nil,
			Label({
				Name = "Text",
				Position = function()
					return UDim2.fromOffset(getLeft(), 0)
				end,
				Size = function()
					return UDim2.new(1, -getLeft() - right - TEXT_INSET, 1, 0)
				end,
				AutomaticSize = Enum.AutomaticSize.None,
				Text = option.Text,
				TextTransparency = 1 - opacity,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = Enum.TextXAlignment.Left,
				Theme = props.Theme,
			}),
			if option.Shortcut and not option.Options then Label({
					Name = "Shortcut",
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -TEXT_INSET, 0, 0),
					Size = UDim2.fromScale(0, 1),
					AutomaticSize = Enum.AutomaticSize.X,
					Text = option.Shortcut,
					TextColor = "Muted",
					TextTransparency = 1 - opacity,
					Theme = props.Theme,
				})
				else nil,
			if option.Options then Icon({
					Name = "Arrow",
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -PADDING, 0.5, 0),
					Icon = "chevron-small-right",
					IconSize = ARROW_SIZE,
					Color = "Muted",
					Transparency = 1 - opacity,
					Theme = props.Theme,
				})
				else nil,
			if option.Options then Submenu(
					option,
					function()
						return row
					end
				)
				else nil,
		})
	end

	return create("ScrollingFrame")({
		Name = "MenuList",
		Active = true,
		Size = function()
			return UDim2.new(1, 0, 0, math.max(math.min(getTotal(), props.MaxHeight()), 0))
		end,
		CanvasSize = function()
			return UDim2.fromOffset(0, getTotal())
		end,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Selectable = false,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = function()
			return palette().ScrollbarThumb
		end,
		TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
		BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
		fluid.action(function(instance: Instance)
			scroller = instance :: ScrollingFrame
		end),
		forValues(entries, Row),
	})
end

return MenuList
