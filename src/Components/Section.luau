--[=[
	@class Section

	Collapsible group header, the one ScriptingPlus stacks its settings
	under: a 28px `Surface` bar with a bold title and a chevron that turns
	to point down when the group is open, and everything you pass as a child
	laid out underneath it. Rows go straight in - a `Section` full of
	`Property` rows is a settings panel.

	The header is one hit target: clicking anywhere on it (the chevron
	included) fires `Activated` with the state it wants to move to.

	```luau
	const fluid = require("@pkg/fluid")
	const Property = require("@components/Property")
	const Section = require("@components/Section")

	local expanded = fluid.source(true)
	local section = Section({
		Text = "Transform",
		Expanded = expanded,
		Activated = function(next)
			expanded(next)
		end,
		Property({ Text = "Anchored" }),
		Property({ Text = "CanCollide" }),
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Cursor = require("@config/Cursor")
const Motion = require("@config/Motion")
const Theme = require("@config/Theme")

const useAnimation = require("@hooks/useAnimation")
const useCursor = require("@hooks/useCursor")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const corner = require("@utils/corner")
const layoutProps = require("@utils/layoutProps")
const resolveProp = require("@utils/resolveProp")

const Label = require("@components/Label")
const Separator = require("@components/Separator")

const create = fluid.create

const HEADER_HEIGHT = 28
const CHEVRON_SIZE = 16
const CHEVRON_CENTER = 16
const TITLE_INDENT = 32
const MARKER_WIDTH = 2
const CARD_RADIUS = 5
const COLLAPSED_ROTATION = -90

--[=[
	@interface Props
	@within Section
	.Text CommonProps.UsedAs<string>?
	.Expanded CommonProps.UsedAs<boolean>?
	.Selected CommonProps.UsedAs<boolean>?
	.Disabled CommonProps.UsedAs<boolean>?
	.Activated ((next: boolean) -> ())?
	.Trailing any
	.Card boolean?
	.Theme Theme.Palette?

	Extends `CommonProps.CommonProps`. Controlled, like `Switch` and
	`Property`: `Expanded` says whether the children show (defaulting to
	open), and `Activated` is handed the state a click asks for - the
	section never flips itself, so the same source can drive "only one
	section open at a time" or nothing at all. The content folds away with an
	animation and is hidden rather than unmounted, so scroll position and any
	state living in those children survive it.

	`Trailing` is an instance at the right end of the header, such as a button that
	adds something to the section.

	`Card` rounds the section and gives it a border, for sections with a space
	between them.

	`Selected` grows a 2px `Accent` marker down the left edge of the section
	you are looking at. `Theme` forces a specific
	palette, same as every other component here.
]=]
export type Props = CommonProps.CommonProps & {
	Text: CommonProps.UsedAs<string>?,
	Expanded: CommonProps.UsedAs<boolean>?,
	Selected: CommonProps.UsedAs<boolean>?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Activated: ((next: boolean) -> ())?,
	Trailing: any,
	Card: boolean?,
	Theme: Theme.Palette?,
}

--[=[
	@within Section

	@param props Section.Props
	@return Frame
]=]
local function Section(props: Props)
	local palette = usePalette(props.Theme)

	local disabled = resolveProp(props.Disabled)
	local selected = resolveProp(props.Selected)
	local expandedProp = resolveProp(props.Expanded)

	local function expanded(): boolean
		local current = fluid.read(expandedProp)
		return current == nil or current == true
	end

	local hovering, bindHover = useHover()
	local setCursor = useCursor()
	local contentHeight = fluid.source(0)

	local function isDisabled(): boolean
		return fluid.read(disabled) == true
	end

	local function isHovered(): boolean
		return hovering() and not isDisabled()
	end

	local headerColor = useAnimation(function()
		return if isHovered() then palette().SurfaceHover else palette().Surface
	end)

	local open = useAnimation(
		function()
			return if expanded() then 1 else 0
		end,
		Motion.Glide
	)

	local rotation = useAnimation(
		function()
			return if expanded() then 0 else COLLAPSED_ROTATION
		end,
		Motion.Snappy
	)

	local marker = useAnimation(
		function()
			return if fluid.read(selected) == true then 1 else 0
		end,
		Motion.Glide
	)

	fluid.effect(function()
		setCursor(if isHovered() then Cursor.PointingHand else nil)
	end)

	return create("Frame")({
		layoutProps(props, "Section", UDim2.fromScale(1, 0)),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = function()
			return palette().Surface
		end,
		BackgroundTransparency = if props.Card then 0 else 1,
		BorderSizePixel = 0,
		if props.Card then {
				corner(CARD_RADIUS),
				create("UIStroke")({
					Color = function()
						return palette().Border
					end,
				}),
			}
			else nil,
		create("UIListLayout")({
			SortOrder = Enum.SortOrder.LayoutOrder,
			FillDirection = Enum.FillDirection.Vertical,
		}),
		create("TextButton")({
			Name = "Header",
			LayoutOrder = 1,
			Size = UDim2.new(1, 0, 0, HEADER_HEIGHT),
			Text = "",
			AutoButtonColor = false,
			BorderSizePixel = 0,
			BackgroundColor3 = headerColor,
			if props.Card then corner(CARD_RADIUS) else nil,
			Active = function()
				return not isDisabled()
			end,
			Activated = function()
				if props.Activated and not isDisabled() then
					props.Activated(not expanded())
				end
			end,
			bindHover,
			Separator({
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Color = function()
					return palette().RowLine
				end,
				Theme = props.Theme,
			}),
			if props.Card then nil
				else create("Frame")({
					Name = "Marker",
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.fromScale(0, 0.5),
					Size = function()
						return UDim2.new(0, MARKER_WIDTH, marker(), 0)
					end,
					BorderSizePixel = 0,
					BackgroundColor3 = function()
						return palette().Accent
					end,
				}),
			create("ImageLabel")({
				Name = "Chevron",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0, CHEVRON_CENTER, 0.5, 0),
				Size = UDim2.fromOffset(CHEVRON_SIZE, CHEVRON_SIZE),
				BackgroundTransparency = 1,
				Image = Constants.ChevronIcon,
				Rotation = rotation,
				ImageColor3 = function()
					return if isDisabled() then palette().TextMuted else palette().Text
				end,
			}),
			Label({
				Name = "Title",
				Size = UDim2.new(1, -TITLE_INDENT - (if props.Trailing then HEADER_HEIGHT else 0), 1, 0),
				Position = UDim2.fromOffset(TITLE_INDENT, 0),
				AutomaticSize = Enum.AutomaticSize.None,
				Text = props.Text,
				TextColor = function()
					return if isDisabled() then "Muted" else "Title"
				end,
				FontWeight = Enum.FontWeight.SemiBold,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = Enum.TextXAlignment.Left,
				Theme = props.Theme,
			}),
			if props.Trailing then create("Frame")({
					Name = "Trailing",
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.fromScale(1, 0),
					Size = UDim2.new(0, HEADER_HEIGHT, 1, 0),
					BackgroundTransparency = 1,
					ZIndex = 2,
					props.Trailing,
				})
				else nil,
		}),
		create("Frame")({
			Name = "Clip",
			LayoutOrder = 2,
			Size = function()
				return UDim2.new(1, 0, 0, math.max(contentHeight() * open(), 0))
			end,
			BackgroundTransparency = 1,
			ClipsDescendants = function()
				return open() ~= 1
			end,
			Visible = function()
				return open() > 0
			end,
			create("Frame")({
				Name = "Content",
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.fromScale(1, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundTransparency = 1,
				fluid.changed(
					"AbsoluteSize",
					function(size: Vector2)
						contentHeight(size.Y)
					end
				),
				create("UIListLayout")({
					SortOrder = Enum.SortOrder.LayoutOrder,
					FillDirection = Enum.FillDirection.Vertical,
				}),
				if props.Card then create("UIPadding")({ PaddingBottom = UDim.new(0, CARD_RADIUS) }) else nil,
				childrenOf(props),
			}),
		}),
	})
end

return Section
