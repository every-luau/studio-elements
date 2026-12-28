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
const layoutProps = require("@utils/layoutProps")
const propertyRows = require("@utils/propertyRows")
const resolveProp = require("@utils/resolveProp")

const Label = require("@components/Label")
const Separator = require("@components/Separator")

const create = fluid.create

const HEADER_HEIGHT = 28
const CHEVRON_SIZE = 16
const CHEVRON_CENTER = 16
const TITLE_INDENT = 32
const MARKER_WIDTH = 2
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

	local function isOpen(): boolean
		return open() == 1
	end

	local owner = {}

	local function setExpanded(isOpening: boolean)
		if props.Activated and not isDisabled() and isOpening ~= fluid.untrack(expanded) then
			props.Activated(isOpening)
		end
	end

	local bindRow = fluid.action(function(instance: Instance)
		if not props.Activated then
			return
		end

		fluid.cleanup(
			propertyRows.add({
				Frame = instance :: GuiObject,
				IsHeader = true,
				Fold = setExpanded,
				Select = function()
					propertyRows.owner(owner)
				end,
				IsSelected = function()
					return propertyRows.owner() == owner
				end,
				Open = function()
					setExpanded(not fluid.untrack(expanded))
				end,
			})
		)
	end)

	fluid.effect(function()
		setCursor(if isHovered() then Cursor.PointingHand else nil)
	end)

	return create("Frame")({
		layoutProps(props, "Section", UDim2.fromScale(1, 0)),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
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
			Active = function()
				return not isDisabled()
			end,
			Activated = function()
				setExpanded(not expanded())
			end,
			bindHover,
			bindRow,
			Separator({
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.fromScale(0, 1),
				Color = function()
					return palette().RowLine
				end,
				Theme = props.Theme,
			}),
			create("Frame")({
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
				return UDim2.new(1, 0, 0, if isOpen() then 0 else math.max(contentHeight() * open(), 0))
			end,
			AutomaticSize = function()
				return if isOpen() then Enum.AutomaticSize.Y else Enum.AutomaticSize.None
			end,
			BackgroundTransparency = 1,
			ClipsDescendants = function()
				return not isOpen()
			end,
			Visible = function()
				return open() > 0
			end,
			create("Frame")({
				Name = "Content",
				AnchorPoint = function()
					return Vector2.new(0, if isOpen() then 0 else 1)
				end,
				Position = function()
					return UDim2.fromScale(0, if isOpen() then 0 else 1)
				end,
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
				childrenOf(props),
			}),
		}),
	})
end

return Section
