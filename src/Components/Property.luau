--[=[
	@class Property

	Studio-style property row, built to the same anatomy as ScriptingPlus's
	settings rows: a 25px row holding two opaque 24px cells, with a 1px
	`Theme.RowLine` line between them and another under the row, so a stack
	of rows reads as a table. The left cell carries the
	property name, indented 30px so a `Branch` glyph or an `Icon` button can
	sit in front of it, with an optional `Info` button pinned 6px off its
	right edge. The right cell is yours: drop a `Switch`, a `Button`, a
	TextBox, anything, and it gets the whole cell, left-aligned behind a
	12px inset.

	The cells paint `Theme.Background`, the darkest color in the palette, so a list
	of rows reads as recessed cells on whatever surface holds it - put them
	straight on a `Background`, or in a `Section`, the way ScriptingPlus lays
	its rows over the panel body. The whole row - name included, not just the
	right cell - is one clickable hit target, so clicking anywhere fires
	`Activated`, matching how you can click a property's name in Roblox's
	own Properties panel to interact with it.

	```luau
	const fluid = require("@pkg/fluid")
	const Property = require("@components/Property")
	const Switch = require("@components/Switch")

	local anchored = fluid.source(false)
	local row = Property({
		Text = "Anchored",
		Activated = function()
			anchored(not anchored())
		end,
		Switch({
			Value = anchored,
			Activated = function(next)
				anchored(next)
			end,
		}),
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
const useDrag = require("@hooks/useDrag")
const useHover = require("@hooks/useHover")
const usePalette = require("@hooks/usePalette")
const childrenOf = require("@utils/childrenOf")
const layoutProps = require("@utils/layoutProps")
const mountWhen = require("@utils/mountWhen")
const resolveIcon = require("@utils/resolveIcon")
const resolveProp = require("@utils/resolveProp")
const textFocus = require("@utils/textFocus")

const Icon = require("@components/Icon")
const Label = require("@components/Label")

const create = fluid.create

const CELL_HEIGHT = Constants.ControlHeight
const LINE = 1
const HANDLE_WIDTH = 7
const DEFAULT_SPLIT = 0.5
const MIN_SPLIT = 0.2
const MAX_SPLIT = 0.8
const DOUBLE_CLICK = 0.35
const NAME_INDENT = 30
const VALUE_INSET = 12
const BRANCH_OFFSET = 12
const GLYPH_SIZE = 12
const NESTED_INDENT = 12
const PIXELS_PER_STEP = 4
const GLYPH_INSET = 6
const BRANCH_MIDDLE = "\u{251C}"
const BRANCH_LAST = "\u{2514}"

--[=[
	@interface Props
	@within Property
	.Text CommonProps.UsedAs<string>?
	.Icon CommonProps.UsedAs<resolveIcon.IconLike>?
	.IconActivated (() -> ())?
	.Branch CommonProps.UsedAs<boolean | "Last">?
	.Nested boolean?
	.Muted boolean?
	.Split CommonProps.UsedAs<number>?
	.SplitChanged ((split: number) -> ())?
	.Info CommonProps.UsedAs<string>?
	.InfoActivated (() -> ())?
	.Selected CommonProps.UsedAs<boolean>?
	.Disabled CommonProps.UsedAs<boolean>?
	.Activated ((onValue: boolean) -> ())?
	.Pressed ((source: GuiObject, follows: boolean) -> ())?
	.Opens CommonProps.UsedAs<boolean>?
	.Scrubbed ((steps: number, fast: boolean) -> ())?
	.MenuRequested ((point: Vector2) -> ())?
	.Theme Theme.Palette?

	Extends `CommonProps.CommonProps`. `Text` is the property name; pass
	whatever value editor you want (a `Switch`, a `Button`, an input, ...)
	as a child instead of a fixed `Value` prop - it renders across the whole
	right cell rather than assuming a specific editor shape.

	Three optional glyphs, each its own button with its own hover tint and
	callback, separate from the row's `Activated` (clicking a nested
	`ImageButton` doesn't bubble to its parent `TextButton` in Roblox):

	- `Icon` is any icon - a star, a lock, a revert arrow - sitting in the
	  30px indent the name leaves free, with `IconActivated`.
	- `Branch` draws the "├" glyph ScriptingPlus puts in front of a row that
	  belongs to the header above it, in that same indent, so a nested row
	  still lines up with an unnested one. "Last" closes the list with a "└".
	  `Icon` wins if both are set.
	- `Info` is an image pinned to the right of the name cell
	  (`Constants.InfoIcon` is the glyph ScriptingPlus uses), with
	  `InfoActivated`. It shows when the row is hovered or selected.

	`Nested` marks a row that is one part of the row above, such as an axis: its name
	moves in and is muted. `Muted` greys the name like `Disabled` does, but the row can
	still be selected, pinned and unfolded, for a value that can only be read.

	`Activated` is a click anywhere on the row, and tells whether it was on the value.
	`Pressed` is a press on the value, even on a button or a TextBox in it. `follows` is
	`false` when that one needs the pointer, such as a TextBox being typed in. `Opens`
	is whether a click on the value does something, which is what the hand cursor shows;
	it is true with `Activated` by default.

	`Scrubbed` lets the name be dragged sideways to change a number, with the steps
	since the last call; `fast` when Shift is down. `MenuRequested` is a right click,
	in the same space as `AbsolutePosition`.

	`Split` is the share of the row the name takes (defaults to 0.5). With
	`SplitChanged`, the line between the two cells can be dragged, and a double
	click puts it back in the middle. Hand the same source to every row, whatever
	section it is in, and they all move together.

	Controlled, like `Switch`: `Selected` reflects whether this is the
	currently-selected row - this component doesn't track "which row is
	selected" itself, since that's inherently a single choice shared across
	a whole list of rows, owned by whichever list renders them. Selecting
	fills the *name* cell with `Accent`, while the value cell stays dark
	and takes a `Selected` border instead, the way ScriptingPlus keeps the
	editor of a selected row readable. Mere hovering (while not selected) gets
	a faint `RowHover` tint on both cells - selection is a persistent choice
	you click into and out of, separate from the transient
	hover state. `Theme` forces a specific palette, same as `Background`/
	`Label`/`Button`/`Separator`.
]=]
export type Props = CommonProps.CommonProps & {
	Text: CommonProps.UsedAs<string>?,
	Icon: CommonProps.UsedAs<resolveIcon.IconLike>?,
	IconActivated: (() -> ())?,
	Branch: CommonProps.UsedAs<(boolean | "Last")?>?,
	Nested: boolean?,
	Muted: boolean?,
	Split: CommonProps.UsedAs<number>?,
	SplitChanged: ((split: number) -> ())?,
	Info: CommonProps.UsedAs<string>?,
	InfoActivated: (() -> ())?,
	Selected: CommonProps.UsedAs<boolean>?,
	Disabled: CommonProps.UsedAs<boolean>?,
	Activated: ((onValue: boolean) -> ())?,
	Pressed: ((source: GuiObject, follows: boolean) -> ())?,
	Opens: CommonProps.UsedAs<boolean>?,
	Locked: boolean?,
	Scrubbed: ((steps: number, fast: boolean) -> ())?,
	MenuRequested: ((point: Vector2) -> ())?,
	Theme: Theme.Palette?,
}

type GlyphSpec = {
	name: string,
	palette: () -> Theme.Palette,
	image: fluid.UsedAs<string>?,
	shown: () -> number,
	disabled: () -> boolean,
	selected: () -> boolean,
	activated: (() -> ())?,
	position: () -> UDim2,
}

local function glyphButton(spec: GlyphSpec)
	local hovering, bindHover = useHover()
	local setCursor = useCursor()

	fluid.effect(function()
		setCursor(if hovering() and spec.activated and not spec.disabled() then Cursor.PointingHand else nil)
	end)

	local color = useAnimation(function()
		return if spec.selected() or hovering() then spec.palette().Text else spec.palette().TextMuted
	end)

	return create("ImageButton")({
		Name = spec.name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = spec.position,
		Size = UDim2.fromOffset(GLYPH_SIZE, GLYPH_SIZE),
		BackgroundTransparency = 1,
		Image = "",
		ZIndex = 2,
		Visible = function()
			local current = fluid.read(spec.image)
			return current ~= nil and current ~= "" and spec.shown() > 0.01
		end,
		Activated = function()
			if spec.activated and not spec.disabled() then
				spec.activated()
			end
		end,
		bindHover,
		Icon({
			Icon = spec.image,
			IconSize = GLYPH_SIZE,
			Color = color,
			Transparency = function()
				return 1 - spec.shown()
			end,
		}),
	})
end

--[=[
	@within Property

	@param props Property.Props
	@return TextButton
]=]
local function Property(props: Props)
	local palette = usePalette(props.Theme)

	local disabled = resolveProp(props.Disabled)
	local text = resolveProp(props.Text)
	local icon = resolveProp(props.Icon)
	local branch = resolveProp(props.Branch)
	local info = resolveProp(props.Info)
	local split = resolveProp(props.Split)
	local selected = resolveProp(props.Selected)
	local opens = resolveProp(props.Opens)

	local hovering, bindHover = useHover()
	local setCursor = useCursor()
	local row: GuiObject? = nil
	local valueCell: GuiObject? = nil

	local function getSplit(): number
		return math.clamp(fluid.read(split) or DEFAULT_SPLIT, MIN_SPLIT, MAX_SPLIT)
	end

	local function isDisabled(): boolean
		return fluid.read(disabled) == true
	end

	local function isSelected(): boolean
		return fluid.read(selected) == true
	end

	local function isHovered(): boolean
		return hovering() and not isDisabled()
	end

	local function has(value: any): boolean
		local current = fluid.read(value)
		return current ~= nil and current ~= ""
	end

	local function canClickValue(): boolean
		local current = fluid.read(opens)
		return if current == nil then props.Activated ~= nil else current
	end

	local function isOnValue(input: InputObject): boolean
		return row ~= nil and input.Position.X - row.AbsolutePosition.X > row.AbsoluteSize.X * getSplit()
	end

	local nameColor = useAnimation(function()
		local current = palette()
		return if isSelected() then current.Selection elseif isHovered() then current.RowHover else current.Background
	end)

	local valueColor = useAnimation(function()
		return if isHovered() and not isSelected() then palette().RowHover else palette().Background
	end)

	local textColor = useAnimation(function()
		return if isDisabled() then palette().TextMuted
			elseif isSelected() then palette().Text
			elseif props.Nested or props.Muted then palette().TextMuted
			else palette().Text
	end)

	local borderTransparency = useAnimation(function()
		return if isSelected() then 0 else 1
	end)

	local nameInset = if props.Nested then NAME_INDENT + NESTED_INDENT else NAME_INDENT

	local infoShown = useAnimation(
		function()
			return if isSelected() or isHovered() then 1 else 0
		end,
		Motion.Glide
	)

	local function isActive(): boolean
		return isHovered() or isSelected()
	end

	local hoveringValue, bindValueHover = useHover()
	local scrubStart = 0
	local movedSteps = 0
	local isFast = false

	local scrubbing, bindScrub = useDrag({
		Enabled = function()
			return props.Scrubbed ~= nil and not isDisabled()
		end,
		Began = function(position, input)
			scrubStart = position.X
			movedSteps = 0
			isFast = input:IsModifierKeyDown(Enum.ModifierKey.Shift)
		end,
		Moved = function(position)
			local steps = math.round((position.X - scrubStart) / PIXELS_PER_STEP)
			if steps ~= movedSteps and props.Scrubbed then
				props.Scrubbed(steps - movedSteps, isFast)
				movedSteps = steps
			end
		end,
	})

	fluid.effect(function()
		local cursor: string? = nil
		if scrubbing() then
			cursor = Cursor.SizeEW
		elseif hoveringValue() and (props.Locked or isDisabled()) then
			cursor = Cursor.Forbidden
		elseif hoveringValue() and canClickValue() then
			cursor = Cursor.PointingHand
		end

		setCursor(cursor, scrubbing())
	end)

	fluid.effect(function()
		local isHovering = hoveringValue() and not isDisabled()
		local cell = valueCell
		if not props.Pressed or not cell or not isHovering then
			return
		end

		for _, descendant in cell:GetDescendants() do
			if not descendant:IsA("GuiButton") and not descendant:IsA("TextBox") then
				continue
			end

			fluid.cleanup(
				descendant.InputBegan:Connect(function(input: InputObject)
					if input.UserInputType == Enum.UserInputType.MouseButton1 and props.Pressed then
						local isTyping = descendant:IsA("TextBox") and textFocus.wasFocused(descendant)
						local keepsPress = descendant:GetAttribute(Constants.KeepsPress) == true

						props.Pressed(descendant, not isTyping and not keepsPress)
					end
				end)
			)
		end
	end)

	local function SplitHandle(setSplit: (split: number) -> ())
		local hoveringHandle, bindHandleHover = useHover()
		local setHandleCursor = useCursor()
		local startX = 0
		local startSplit = 0
		local lastPress = 0

		local dragging, bindDrag = useDrag({
			Began = function(position)
				local now = os.clock()
				if now - lastPress < DOUBLE_CLICK then
					setSplit(DEFAULT_SPLIT)
				end

				lastPress = now
				startX = position.X
				startSplit = getSplit()
			end,
			Moved = function(position)
				if row and position.X ~= startX then
					local moved = (position.X - startX) / math.max(row.AbsoluteSize.X, 1)
					setSplit(math.clamp(startSplit + moved, MIN_SPLIT, MAX_SPLIT))
				end
			end,
		})

		local shown = useAnimation(function()
			return if hoveringHandle() or dragging() then 1 else 0
		end)

		fluid.effect(function()
			setHandleCursor(if hoveringHandle() or dragging() then Cursor.SplitEW else nil, dragging())
		end)

		return create("Frame")({
			Name = "SplitHandle",
			Active = true,
			AnchorPoint = Vector2.new(0.5, 0),
			Position = function()
				return UDim2.fromScale(getSplit(), 0)
			end,
			Size = UDim2.new(0, HANDLE_WIDTH, 1, 0),
			BackgroundTransparency = 1,
			ZIndex = 3,
			bindHandleHover,
			bindDrag,
			create("Frame")({
				Name = "Line",
				Position = UDim2.fromOffset((HANDLE_WIDTH - LINE) / 2, 0),
				Size = UDim2.new(0, LINE, 1, 0),
				BackgroundColor3 = function()
					return palette().Selected
				end,
				BackgroundTransparency = function()
					return 1 - shown()
				end,
				BorderSizePixel = 0,
			}),
		})
	end

	local function SelectedBorder()
		return create("UIStroke")({
			Name = "Border",
			Color = function()
				return palette().Accent
			end,
			Transparency = borderTransparency,
			ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			BorderStrokePosition = Enum.BorderStrokePosition.Inner,
		})
	end

	local function InfoButton()
		return glyphButton({
			name = "Info",
			palette = palette,
			image = info,
			shown = infoShown,
			disabled = isDisabled,
			selected = isSelected,
			activated = props.InfoActivated,
			position = function()
				return UDim2.new(getSplit(), -GLYPH_INSET - GLYPH_SIZE / 2, 0.5, 0)
			end,
		})
	end

	return create("TextButton")({
		layoutProps(props, "Property", UDim2.new(1, 0, 0, Constants.RowHeight)),
		Text = "",
		AutoButtonColor = false,
		BackgroundColor3 = function()
			return palette().RowLine
		end,
		BorderSizePixel = 0,
		Active = function()
			return not isDisabled()
		end,
		InputBegan = function(input: InputObject)
			if input.UserInputType == Enum.UserInputType.MouseButton1
				and props.Pressed
				and not isDisabled()
				and isOnValue(input) then
				props.Pressed(row :: any, true)
			end
		end,
		Activated = function(input: InputObject)
			if props.Activated and not isDisabled() then
				props.Activated(isOnValue(input))
			end
		end,
		MouseButton2Up = function(x: number, y: number)
			if props.MenuRequested then
				props.MenuRequested(Vector2.new(x, y))
			end
		end,
		bindHover,
		fluid.action(function(instance: Instance)
			row = instance :: GuiObject
		end),
		if props.SplitChanged then mountWhen(
				hovering,
				function()
					return SplitHandle(props.SplitChanged :: any)
				end
			)
			else nil,
		if props.Info then mountWhen(isActive, InfoButton) else nil,
		create("Frame")({
			Name = "Name",
			Size = function()
				return UDim2.new(getSplit(), 0, 1, -LINE)
			end,
			BackgroundColor3 = nameColor,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			bindScrub,
			Label({
				Name = "Text",
				AutomaticSize = Enum.AutomaticSize.None,
				Position = UDim2.fromOffset(nameInset, 0),
				Size = function()
					local reserved = if has(info) then GLYPH_SIZE + GLYPH_INSET * 2 else 0
					return UDim2.new(1, -nameInset - reserved, 1, 0)
				end,
				Text = text,
				TextColor = textColor,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = Enum.TextXAlignment.Left,
				Theme = props.Theme,
			}),
		}),
		if props.Icon then glyphButton({
				name = "Icon",
				palette = palette,
				image = icon,
				shown = function()
					return 1
				end,
				disabled = isDisabled,
				selected = isSelected,
				activated = props.IconActivated,
				position = function()
					return UDim2.new(0, NAME_INDENT - GLYPH_INSET - GLYPH_SIZE / 2, 0.5, -LINE / 2)
				end,
			})
			else nil,
		if props.Branch then Label({
				Name = "Branch",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new(0, BRANCH_OFFSET, 0.5, -LINE / 2),
				Size = UDim2.fromOffset(NAME_INDENT - BRANCH_OFFSET, CELL_HEIGHT),
				AutomaticSize = Enum.AutomaticSize.None,
				ZIndex = 2,
				Visible = function()
					local current = fluid.read(branch)
					return current ~= nil and current ~= false and not has(icon)
				end,
				Text = function()
					return if fluid.read(branch) == "Last" then BRANCH_LAST else BRANCH_MIDDLE
				end,
				TextColor = textColor,
				TextXAlignment = Enum.TextXAlignment.Left,
				Theme = props.Theme,
			})
			else nil,
		create("Frame")({
			Name = "Value",
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
			Size = function()
				return UDim2.new(1 - getSplit(), -LINE, 1, -LINE)
			end,
			BackgroundColor3 = valueColor,
			BorderSizePixel = 0,
			bindValueHover,
			fluid.action(function(instance: Instance)
				valueCell = instance :: GuiObject
			end),
			mountWhen(isSelected, SelectedBorder),
			create("UIPadding")({
				PaddingLeft = UDim.new(0, VALUE_INSET),
				PaddingRight = UDim.new(0, VALUE_INSET),
			}),
			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Horizontal,
				SortOrder = Enum.SortOrder.LayoutOrder,
				HorizontalAlignment = Enum.HorizontalAlignment.Left,
				VerticalAlignment = Enum.VerticalAlignment.Center,
				Padding = UDim.new(0, Constants.Spacing),
			}),
			childrenOf(props),
		}),
	})
end

return Property
