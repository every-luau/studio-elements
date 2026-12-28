--[=[
	@class OptionList

	The list of choices inside `Dropdown`, `Combobox` and `Command`.
	The row under the pointer or the arrow keys fades in, the one it leaves fades
	out, and the current value is checked.
]=]

const UserInputService = game:GetService("UserInputService")

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Icons = require("@config/Icons")
const Motion = require("@config/Motion")
const Theme = require("@config/Theme")

const useAnimation = require("@hooks/useAnimation")
const useFade = require("@hooks/useFade")
const usePalette = require("@hooks/usePalette")
const corner = require("@utils/corner")
const forValues = require("@utils/forValues")
const normalizeOptions = require("@utils/normalizeOptions")
const overlayStack = require("@utils/overlayStack")
const resolveProp = require("@utils/resolveProp")
const textFocus = require("@utils/textFocus")

const Icon = require("@components/Icon")
const Label = require("@components/Label")

const create = fluid.create

const ROW_HEIGHT = 24
const DESCRIPTION_HEIGHT = 40
const HEADER_HEIGHT = 24
const PADDING = 4
const TEXT_INSET = 8
const ICON_SIZE = 16
const EMPTY_HEIGHT = 40
const MAX_HEIGHT = 200
const OVERSCAN = 96
const SCROLL_STEP = 24
const INSTANT: Motion.Transition = { tween = { duration = 0 } }

type Option = normalizeOptions.Option

type Slot = { Y: number, Height: number, Shown: boolean, Order: number }

type Layout = {
	Options: { [any]: Slot },
	Headers: { [string]: Slot },
	Visible: { Option },
	Total: number,
}

--[=[
	@interface Controller
	@within OptionList
	.Move (direction: number) -> ()
	.Submit () -> ()

	Drives the list from a search box that has the keyboard focus.
]=]
export type Controller = { Move: (direction: number) -> (), Submit: () -> () }

--[=[
	@interface Props
	@within OptionList
	.Options CommonProps.UsedAs<{ normalizeOptions.OptionLike }>
	.Active () -> boolean
	.Activated (option: normalizeOptions.Option) -> ()
	.Value CommonProps.UsedAs<any>
	.Query (() -> string)?
	.MaxHeight number?
	.EmptyText string?
	.Ref ((controller: Controller) -> ())?
	.Theme Theme.Palette?

	`Active` tells whether the list is on screen: it listens to the arrow keys
	only then. Options
	sharing a `Group` have to follow each other.
]=]
export type Props = {
	Options: CommonProps.UsedAs<{ normalizeOptions.OptionLike }>,
	Active: () -> boolean,
	Activated: (option: Option) -> (),
	Value: CommonProps.UsedAs<any>,
	Query: (() -> string)?,
	MaxHeight: number?,
	EmptyText: string?,
	Ref: ((controller: Controller) -> ())?,
	Theme: Theme.Palette?,
}

local function matches(option: Option, query: string): boolean
	if query == "" then
		return true
	end

	local haystack = string.lower(`{option.Text} {option.Description or ""} {option.Group or ""}`)
	for word in string.gmatch(string.lower(query), "%S+") do
		if not string.find(haystack, word, 1, true) then
			return false
		end
	end

	return true
end

local function getHeight(option: Option): number
	return if option.Description then DESCRIPTION_HEIGHT else ROW_HEIGHT
end

local function computeLayout(options: { Option }, query: string): Layout
	local layout: Layout = { Options = {}, Headers = {}, Visible = {}, Total = 0 }
	local y = PADDING
	local index = 0

	while index < #options do
		local group = options[index + 1].Group
		local headerSlot: Slot? = nil

		if group then
			headerSlot = { Y = y, Height = HEADER_HEIGHT, Shown = false, Order = #layout.Visible + 1 }
			layout.Headers[group] = headerSlot :: Slot
		end

		while index < #options and options[index + 1].Group == group do
			index += 1
			local option = options[index]
			local shown = matches(option, query)

			if shown and headerSlot and not headerSlot.Shown then
				headerSlot.Shown = true
				y += HEADER_HEIGHT
			end

			if shown then
				table.insert(layout.Visible, option)
			end

			layout.Options[option] = {
				Y = y,
				Height = getHeight(option),
				Shown = shown,
				Order = math.max(#layout.Visible, 1),
			}

			if shown then
				y += getHeight(option)
			end
		end
	end

	layout.Total = if #layout.Visible == 0 then EMPTY_HEIGHT else y + PADDING

	return layout
end

--[=[
	@within OptionList

	@param props OptionList.Props
	@return Frame
]=]
local function OptionList(props: Props)
	local palette = usePalette(props.Theme)

	local optionsProp = resolveProp(props.Options) :: any
	local value = resolveProp(props.Value)
	local maxHeight = props.MaxHeight or MAX_HEIGHT
	local highlighted = fluid.source(1)
	local scroller: ScrollingFrame? = nil

	local function getQuery(): string
		return if props.Query then props.Query() else ""
	end

	local options = fluid.derive(function()
		return normalizeOptions(fluid.read(optionsProp))
	end)

	local hasIcons = fluid.derive(function()
		for _, option in options() do
			if option.Icon then
				return true
			end
		end

		return false
	end)

	local groups = fluid.derive(function()
		local names: { string } = {}
		for _, option in options() do
			if option.Group and not table.find(names, option.Group) then
				table.insert(names, option.Group)
			end
		end

		return names
	end)

	local layout = fluid.derive(function()
		return computeLayout(options(), getQuery())
	end)

	local scrolled = fluid.source(0)

	local onScreen = fluid.derive(function(): { Option }
		local current = layout()
		local top = scrolled() - OVERSCAN
		local bottom = top + maxHeight + OVERSCAN * 2
		local list: { Option } = {}

		for _, option in current.Visible do
			local slot = current.Options[option]
			if slot.Y > bottom then
				break
			end

			if slot.Y + slot.Height >= top then
				table.insert(list, option)
			end
		end

		return list
	end)

	local height = useAnimation(
		function()
			return math.min(layout().Total, maxHeight)
		end,
		function()
			return if getQuery() == "" then INSTANT else Motion.Glide
		end
	)

	local emptyShown = useFade(function()
		return #layout().Visible == 0
	end)

	local function getHighlighted(): Option?
		return layout().Visible[highlighted()]
	end

	local function scrollToHighlighted()
		local option = getHighlighted()
		if not scroller or not option then
			return
		end

		local slot = layout().Options[option]
		local top = scroller.CanvasPosition.Y
		local bottom = top + scroller.AbsoluteWindowSize.Y

		if slot.Y - PADDING < top then
			scroller.CanvasPosition = Vector2.new(0, slot.Y - PADDING)
		elseif slot.Y + slot.Height + PADDING > bottom then
			scroller.CanvasPosition = Vector2.new(0, slot.Y + slot.Height + PADDING - scroller.AbsoluteWindowSize.Y)
		end
	end

	local function move(direction: number)
		local count = #layout().Visible
		if count == 0 then
			return
		end

		highlighted((highlighted() - 1 + direction) % count + 1)
		scrollToHighlighted()
	end

	local function submit()
		local option = getHighlighted()
		if option and not option.Disabled then
			props.Activated(option)
		end
	end

	if props.Ref then
		props.Ref({ Move = move, Submit = submit })
	end

	fluid.cleanup(
		overlayStack.listen(function(key: Enum.KeyCode)
			if not props.Active() then
				return
			end

			if key == Enum.KeyCode.Down then
				move(1)
			elseif key == Enum.KeyCode.Up then
				move(-1)
			elseif key == Enum.KeyCode.Tab and not textFocus.isBusy() then
				move(if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then -1 else 1)
			elseif key == Enum.KeyCode.Return then
				submit()
			end
		end)
	)

	fluid.effect(function()
		getQuery()
		highlighted(1)
	end)

	fluid.effect(function()
		if not props.Active() then
			return
		end

		fluid.untrack(function()
			local current = fluid.read(value)
			highlighted(1)

			for index, option in layout().Visible do
				if option.Value == current then
					highlighted(index)
				end
			end

			scrollToHighlighted()
		end)
	end)

	local function Header(group: string)
		local function getSlot(): Slot
			return layout().Headers[group] or { Y = 0, Height = HEADER_HEIGHT, Shown = false, Order = 1 }
		end

		return Label({
			Name = group,
			Position = function()
				return UDim2.fromOffset(PADDING + TEXT_INSET, getSlot().Y)
			end,
			Size = UDim2.new(1, -(PADDING + TEXT_INSET) * 2, 0, HEADER_HEIGHT),
			AutomaticSize = Enum.AutomaticSize.None,
			Text = group,
			TextColor = "Muted",
			Visible = function()
				return getSlot().Shown
			end,
			TextXAlignment = Enum.TextXAlignment.Left,
			Theme = props.Theme,
		})
	end

	local function Row(option: Option)
		local function getSlot(): Slot
			return layout().Options[option] or { Y = 0, Height = 0, Shown = false, Order = 1 }
		end

		local function isSelected(): boolean
			local current = fluid.read(value)
			return current ~= nil and current == option.Value
		end

		local function isHighlighted(): boolean
			return getHighlighted() == option
		end

		local textOpacity = if option.Disabled then 0.45 else 1
		local shown = useFade(function()
			return getSlot().Shown
		end)

		local highlight = useFade(isHighlighted)
		local check = useFade(isSelected)

		local function textTransparency(): number
			return 1 - textOpacity * shown()
		end

		local function getLeft(): number
			return TEXT_INSET + (if hasIcons() then ICON_SIZE + 8 else 0)
		end

		return create("TextButton")({
			Name = option.Text,
			Position = function()
				return UDim2.fromOffset(PADDING, getSlot().Y)
			end,
			Size = UDim2.new(1, -PADDING * 2, 0, getHeight(option)),
			BackgroundColor3 = function()
				return palette().SurfaceHover
			end,
			BackgroundTransparency = function()
				return 1 - highlight() * shown()
			end,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = false,
			Visible = function()
				return getSlot().Shown
			end,
			MouseMoved = function()
				local index = table.find(layout().Visible, option)
				if index then
					highlighted(index)
				end
			end,
			Activated = function()
				if not option.Disabled then
					props.Activated(option)
				end
			end,
			corner(),
			create("Frame")({
				Name = "Content",
				Size = UDim2.fromScale(1, 1),
				BackgroundTransparency = 1,
				if option.Icon then Icon({
						AnchorPoint = Vector2.new(0, 0.5),
						Position = UDim2.new(0, TEXT_INSET, 0.5, 0),
						Icon = option.Icon,
						IconSize = ICON_SIZE,
						Transparency = textTransparency,
						Theme = props.Theme,
					})
					else nil,
				Label({
					Name = "Text",
					Position = function()
						return UDim2.fromOffset(getLeft(), if option.Description then 3 else 0)
					end,
					Size = function()
						return UDim2.new(1, -getLeft() - 28, 0, if option.Description then 18 else ROW_HEIGHT)
					end,
					AutomaticSize = Enum.AutomaticSize.None,
					Text = option.Text,
					TextTransparency = textTransparency,
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextXAlignment = Enum.TextXAlignment.Left,
					Theme = props.Theme,
				}),
				if option.Description then Label({
						Name = "Description",
						Position = function()
							return UDim2.fromOffset(getLeft(), 19)
						end,
						Size = function()
							return UDim2.new(1, -getLeft() - 28, 0, 18)
						end,
						AutomaticSize = Enum.AutomaticSize.None,
						Text = option.Description,
						TextColor = "Muted",
						TextTransparency = textTransparency,
						TextTruncate = Enum.TextTruncate.AtEnd,
						TextXAlignment = Enum.TextXAlignment.Left,
						Theme = props.Theme,
					})
					else nil,
				if option.Shortcut then Label({
						Name = "Shortcut",
						AnchorPoint = Vector2.new(1, 0),
						Position = UDim2.new(1, -TEXT_INSET, 0, 0),
						Size = UDim2.fromScale(0, 1),
						AutomaticSize = Enum.AutomaticSize.X,
						Text = option.Shortcut,
						TextColor = "Muted",
						TextTransparency = textTransparency,
						Theme = props.Theme,
					})
					else nil,
				create("ImageLabel")({
					Name = "Check",
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.new(1, -TEXT_INSET - 7, 0.5, 0),
					Size = UDim2.fromOffset(14, 14),
					BackgroundTransparency = 1,
					Image = Icons.Check,
					ImageColor3 = function()
						return palette().Accent
					end,
					ImageTransparency = function()
						return 1 - check() * shown()
					end,
				}),
			}),
		})
	end

	return create("ScrollingFrame")({
		Name = "OptionList",
		Size = function()
			return UDim2.new(1, 0, 0, height())
		end,
		CanvasSize = function()
			return UDim2.fromOffset(0, layout().Total)
		end,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Selectable = false,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = function()
			return palette().ScrollbarThumb
		end,
		ScrollBarImageTransparency = function()
			return if layout().Total > maxHeight then 0 else 1
		end,
		TopImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
		BottomImage = "rbxasset://textures/ui/Scroll/scroll-middle.png",
		fluid.action(function(instance: Instance)
			scroller = instance :: ScrollingFrame
		end),
		forValues(groups, Header),
		fluid.changed(
			"CanvasPosition",
			function(position: Vector2)
				scrolled(position.Y // SCROLL_STEP * SCROLL_STEP)
			end
		),
		forValues(onScreen, Row),
		Label({
			Name = "Empty",
			Size = UDim2.new(1, 0, 0, EMPTY_HEIGHT),
			AutomaticSize = Enum.AutomaticSize.None,
			Text = props.EmptyText or "Cannot find anything",
			TextColor = "Muted",
			TextTransparency = function()
				return 1 - emptyShown()
			end,
			Visible = function()
				return #layout().Visible == 0
			end,
			Theme = props.Theme,
		}),
	})
end

return OptionList
