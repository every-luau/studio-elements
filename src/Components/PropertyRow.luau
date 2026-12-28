--[=[
	@class PropertyRow

	A row of `PropertyGrid`: a name, the editor that suits the value, and one row
	per number when a vector or a `UDim2` is unfolded. `AttributeEditor` uses it
	too, and so can a panel of your own.
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Theme = require("@config/Theme")

const childrenOf = require("@utils/childrenOf")
const clipboard = require("@utils/clipboard")
const describeValue = require("@utils/describeValue")
const forValues = require("@utils/forValues")
const layoutProps = require("@utils/layoutProps")
const normalizeOptions = require("@utils/normalizeOptions")
const numericCodecs = require("@utils/numericCodecs")
const propertyRows = require("@utils/propertyRows")
const resolveIcon = require("@utils/resolveIcon")
const textFocus = require("@utils/textFocus")
const toLuau = require("@utils/toLuau")

const AnchorPointField = require("@components/AnchorPointField")
const Checkbox = require("@components/Checkbox")
const ColorPicker = require("@components/ColorPicker")
const Combobox = require("@components/Combobox")
const ContextMenu = require("@components/ContextMenu")
const Dropdown = require("@components/Dropdown")
const Input = require("@components/Input")
const InstancePicker = require("@components/InstancePicker")
const Label = require("@components/Label")
const NumericInput = require("@components/NumericInput")
const Property = require("@components/Property")
const SequenceField = require("@components/SequenceField")
const Switch = require("@components/Switch")
const VectorInput = require("@components/VectorInput")

const create = fluid.create

const ANCHOR_POINT = "AnchorPoint"
const MIXED_PRECISION = 1000
const DECIMALS = 3
const SCALE_STEP = 0.05
const FAST_FACTOR = 10
const DOUBLE_CLICK = 0.35
const SEARCH_FROM = 5

--[=[
	@interface PropertyInfo
	@within PropertyRow
	.Name string
	.Get () -> any
	.Set ((value: any) -> ())?
	.Category string?
	.Options { normalizeOptions.OptionLike }?
	.Min number?
	.Max number?
	.Step number?
	.ClassName string?
	.Clearable boolean?
	.IsAnchor boolean?
	.IsSwitch boolean?
	.IsMixed ((pick: ((value: any) -> any)?) -> boolean)?
	.Update ((change: (value: any) -> any) -> ())?
	.Render (() -> any)?
	.Default any
	.IsModified (() -> boolean)?
	.Reset (() -> ())?
	.Action { Icon: resolveIcon.IconLike, Activated: () -> () }?

	Without `Set` the row is read only. The editor follows the type that `Get`
	returns when the row is built: booleans, strings, numbers, vectors, `UDim2`,
	`CFrame` (its position), colors, sequences and enums have one, anything else is
	shown as text. `Options` makes it a combobox, `IsSwitch` shows a boolean as a `Switch`, `ClassName` a picker for an
	instance of that class, `IsAnchor` a grid of nine points for a `Vector2` (a
	property named `AnchorPoint` has it on its own), and `Render` replaces it.

	A row can stand for several values. `IsMixed` tells whether they differ, or
	whether what `pick` takes from each one does. `Update` applies `change` to
	each value, so that editing X leaves every Y where it is; without it, the
	result for `Get` goes to `Set`.

	`Default` is the value the row starts from, for the search `modified` of
	`PropertyGrid`. `IsModified` answers instead of comparing with it. `Reset`
	puts the default back; with `Default` it is not needed.

	`Action` is a small button at the end of the name, shown when the pointer is over the
	row, such as `circle-i` to explain it. In a `PropertyGrid` it takes the place of the pin.
]=]
export type PropertyInfo = {
	Name: string,
	Get: () -> any,
	Set: ((value: any) -> ())?,
	Category: string?,
	Options: { normalizeOptions.OptionLike }?,
	Min: number?,
	Max: number?,
	Step: number?,
	ClassName: string?,
	Clearable: boolean?,
	IsAnchor: boolean?,
	IsSwitch: boolean?,
	IsMixed: ((pick: ((value: any) -> any)?) -> boolean)?,
	Update: ((change: (value: any) -> any) -> ())?,
	Render: (() -> any)?,
	Default: any,
	IsModified: (() -> boolean)?,
	Reset: (() -> ())?,
	Action: { Icon: resolveIcon.IconLike, Activated: () -> () }?,
}

--[=[
	@interface MenuOption
	@within PropertyRow
	.Text string
	.Icon resolveIcon.IconLike?
	.Group string?
	.Shortcut string?
	.Disabled boolean?
	.Activated () -> ()

	Options with another `Group` have a line between them.
]=]
export type MenuOption = {
	Text: string,
	Icon: resolveIcon.IconLike?,
	Group: string?,
	Shortcut: string?,
	Disabled: boolean?,
	Activated: () -> (),
}

--[=[
	@interface Props
	@within PropertyRow
	.Info PropertyInfo
	.SelectedPart () -> number?
	.Activated (part: number) -> ()
	.Owner any
	.Split CommonProps.UsedAs<number>?
	.SplitChanged ((split: number) -> ())?
	.Unfolded (() -> boolean)?
	.UnfoldedChanged ((unfolded: boolean) -> ())?
	.Glyph CommonProps.UsedAs<resolveIcon.IconLike>?
	.GlyphActivated (() -> ())?
	.RenameRequested (() -> ())? -- F2
	.MenuOptions (() -> { MenuOption })?
	.Theme Theme.Palette?

	A part is the number of a row under this one, such as 2 for Y, and 0 is the row
	itself. `Glyph` is a small button at the end of the name, shown when the pointer
	is over the row.

	A click on the value selects the row and opens its editor, and a double click on the
	name does too. A press can also go from one row to another: the one it is released on
	opens. `Owner` is any table that stands for the list, so that only one list has a
	selected row at a time.

	A right click on the name opens a menu that copies the value, as text or as Luau
	code, and puts the default back. `MenuOptions` adds lines to it. The name of a
	number can also be dragged sideways to change it.
]=]
export type Props = CommonProps.CommonProps & {
	Info: PropertyInfo,
	SelectedPart: () -> number?,
	Activated: (part: number) -> (),
	Owner: any,
	Split: CommonProps.UsedAs<number>?,
	SplitChanged: ((split: number) -> ())?,
	Unfolded: (() -> boolean)?,
	UnfoldedChanged: ((unfolded: boolean) -> ())?,
	Glyph: CommonProps.UsedAs<resolveIcon.IconLike>?,
	GlyphActivated: (() -> ())?,
	RenameRequested: (() -> ())?,
	MenuOptions: (() -> { MenuOption })?,
	Theme: Theme.Palette?,
}

type Open = (typed: string?) -> ()

type Editing = {
	Open: Open?,
	Types: ("Text" | "Number")?,
	IsField: boolean?,
}

const NO_EDITING: Editing = {}

local lastClicked: any = nil
local lastClickedAt = 0

type Numeric = {
	Codec: numericCodecs.Codec,
	Read: (value: any) -> numericCodecs.NumericValue,
	Write: (value: any, nextValue: any) -> any,
}

local function enumOptions(enumType: Enum): { normalizeOptions.OptionLike }
	local options = {}
	for _, item in enumType:GetEnumItems() do
		table.insert(options, { Value = item, Text = item.Name })
	end

	return options
end

local function getNumeric(info: PropertyInfo): Numeric?
	if info.Render or info.Options then
		return nil
	end

	local kind = typeof(fluid.untrack(info.Get))
	if kind == "CFrame" then
		return {
			Codec = numericCodecs.Vector3,
			Read = function(value: CFrame)
				return value.Position
			end,
			Write = function(value: CFrame, position: Vector3)
				return value.Rotation + position
			end,
		}
	end

	local codec = numericCodecs[kind]
	if not codec then
		return nil
	end

	return {
		Codec = codec,
		Read = function(value)
			return value
		end,
		Write = function(_value, nextValue)
			return nextValue
		end,
	}
end

local function isMixed(info: PropertyInfo, pick: ((value: any) -> any)?): boolean
	return info.IsMixed ~= nil and info.IsMixed(pick)
end

local function update(info: PropertyInfo, change: (value: any) -> any)
	if info.Update then
		info.Update(change)
	elseif info.Set then
		info.Set(change(fluid.untrack(info.Get)))
	end
end

local function getPart(numeric: Numeric, value: any, index: number): number
	return numeric.Codec.Unpack(numeric.Read(value))[index]
end

local function isPartMixed(info: PropertyInfo, numeric: Numeric, index: number): boolean
	return isMixed(
		info,
		function(value)
			return math.round(getPart(numeric, value, index) * MIXED_PRECISION)
		end
	)
end

local function changePart(info: PropertyInfo, numeric: Numeric, index: number, change: (current: number) -> number)
	update(
		info,
		function(value)
			local parts = numeric.Codec.Unpack(numeric.Read(value))
			parts[index] = change(parts[index])

			return numeric.Write(value, numeric.Codec.Pack(parts))
		end
	)
end

local function getStep(info: PropertyInfo, numeric: Numeric, part: number): number
	local whole = numeric.Codec.Whole
	if whole[part] then
		return math.max(math.round(info.Step or 1), 1)
	end

	return info.Step or (if next(whole) then SCALE_STEP else 1)
end

local function changeParts(info: PropertyInfo, numeric: Numeric, change: (parts: { number }) -> { number })
	update(
		info,
		function(value)
			local parts = change(numeric.Codec.Unpack(numeric.Read(value)))
			return numeric.Write(value, numeric.Codec.Pack(parts))
		end
	)
end

local function VectorEditor(info: PropertyInfo, numeric: Numeric, ref: (box: TextBox) -> (), theme: Theme.Palette?)
	return VectorInput(
		{
			Bare = true,
			Value = function()
				return numeric.Read(info.Get())
			end,
			Mixed = function(index: number)
				return isPartMixed(info, numeric, index)
			end,
			Min = info.Min,
			Max = info.Max,
			Disabled = info.Set == nil,
			PartsChanged = function(change: (parts: { number }) -> { number })
				changeParts(info, numeric, change)
			end,
			Ref = ref,
			Theme = theme,
		} :: any
	)
end

local function NumericEditor(info: PropertyInfo, numeric: Numeric, ref: (box: TextBox) -> (), theme: Theme.Palette?)
	return NumericInput(
		{
			Bare = true,
			Value = function()
				return numeric.Read(info.Get())
			end,
			Mixed = function(index: number)
				return isPartMixed(info, numeric, index)
			end,
			Min = info.Min,
			Max = info.Max,
			Step = info.Step,
			Disabled = info.Set == nil,
			PartChanged = function(index: number, change: (current: number) -> number)
				changePart(info, numeric, index, change)
			end,
			Ref = ref,
			Theme = theme,
		} :: any
	)
end

local function PartEditor(
	info: PropertyInfo,
	numeric: Numeric,
	part: number,
	ref: (box: TextBox) -> (),
	theme: Theme.Palette?
)
	local whole = numeric.Codec.Whole[part]
	return NumericInput(
		{
			Bare = true,
			Value = function()
				return getPart(numeric, info.Get(), part)
			end,
			Mixed = function()
				return isPartMixed(info, numeric, part)
			end,
			Min = info.Min,
			Max = info.Max,
			Step = getStep(info, numeric, part),
			Decimals = if whole then 0 else nil,
			Disabled = info.Set == nil,
			PartChanged = function(_index: number, change: (current: number) -> number)
				changePart(info, numeric, part, change)
			end,
			Ref = ref,
			Theme = theme,
		} :: any
	)
end

local function trackBox(info: PropertyInfo, types: "Text" | "Number"): (Editing, (box: TextBox) -> ())
	local textBox: TextBox? = nil

	local editing: Editing = if info.Set == nil then NO_EDITING
		else {
			Types = types,
			IsField = true,
			Open = function(typed)
				if textBox then
					textFocus.open(textBox, typed)
				end
			end,
		}

	return
		editing,
		function(box)
			textBox = box
		end
end

local function Editor(info: PropertyInfo, theme: Theme.Palette?): (any, Editing)
	local get = info.Get
	local readOnly = info.Set == nil
	local sample = fluid.untrack(get)
	local kind = typeof(sample)
	local openPopup: Open? = nil

	local function set(value: any)
		if info.Set then
			info.Set(value)
		end
	end

	local function mixed(): boolean
		return isMixed(info)
	end

	local function setOpenPopup(open: Open)
		openPopup = open
	end

	local function getPopup(types: ("Text" | "Number")?): Editing
		return if readOnly then NO_EDITING
			else {
				Types = types,
				Open = function(typed)
					if openPopup then
						openPopup(typed)
					end
				end,
			}
	end

	local function getValue(): any
		return if mixed() then nil else get()
	end

	local function getPlaceholder(): string
		return if mixed() then Constants.MixedText else "none"
	end

	if info.Render then
		return info.Render(), NO_EDITING
	end

	if info.Options or kind == "EnumItem" then
		local options: { normalizeOptions.OptionLike } = info.Options or enumOptions(sample.EnumType)
		local isLong = #options >= SEARCH_FROM

		if not isLong then
			return
				Dropdown(
					{
						Bare = true,
						Options = options,
						Value = getValue,
						Placeholder = getPlaceholder,
						Disabled = readOnly,
						Changed = set,
						OpenRef = setOpenPopup,
						Theme = theme,
					} :: any
				),
				getPopup()
		end

		return
			Combobox(
				{
					Bare = true,
					Options = options,
					Value = getValue,
					Placeholder = getPlaceholder,
					SearchPlaceholder = "Search...",
					Disabled = readOnly,
					Changed = set,
					OpenRef = setOpenPopup,
					Theme = theme,
				} :: any
			),
			getPopup("Text")
	end

	if info.ClassName then
		return
			InstancePicker(
				{
					Bare = true,
					Value = getValue,
					Placeholder = getPlaceholder,
					ClassName = info.ClassName,
					Clearable = info.Clearable,
					Disabled = readOnly,
					Changed = set,
					OpenRef = setOpenPopup,
					Theme = theme,
				} :: any
			),
			getPopup()
	end

	if kind == "boolean" then
		local editing: Editing = if readOnly then NO_EDITING
			else {
				Open = function()
					set(mixed() or not get())
				end,
			}

		if info.IsSwitch then
			return
				Switch({
					Value = get,
					Mixed = mixed,
					Disabled = readOnly,
					Activated = set,
					Theme = theme,
				}),
				editing
		end

		return
			Checkbox({
				Value = function(): any
					return if mixed() then "Mixed" else get()
				end,
				Disabled = readOnly,
				Activated = set,
				Theme = theme,
			}),
			editing
	end

	if kind == "string" then
		local editing, setBox = trackBox(info, "Text")

		local function getText(): string
			return if mixed() then "" else get()
		end

		return
			Input(
				{
					Bare = true,
					Value = getText,
					Placeholder = function()
						return if mixed() then Constants.MixedText else ""
					end,
					Disabled = readOnly,
					Committed = function(text: string)
						if text ~= getText() then
							set(text)
						end
					end,
					Ref = setBox,
					Theme = theme,
				} :: any
			),
			editing
	end

	if kind == "Vector2" and (info.IsAnchor or info.Name == ANCHOR_POINT) then
		return
			AnchorPointField(
				{
					Bare = true,
					Value = get,
					Mixed = mixed,
					Disabled = readOnly,
					Changed = set,
					PartsChanged = function(change: (parts: { number }) -> { number })
						local anchor = getNumeric(info)
						if anchor then
							changeParts(info, anchor, change)
						end
					end,
					OpenRef = setOpenPopup,
					Theme = theme,
				} :: any
			),
			getPopup("Number")
	end

	local numeric = getNumeric(info)
	if numeric then
		local editing, setBox = trackBox(info, "Number")
		local isVector = #numeric.Codec.Names > 1

		return
			if isVector then VectorEditor(info, numeric, setBox, theme) else NumericEditor(info, numeric, setBox, theme),
			editing
	end

	if kind == "ColorSequence" or kind == "NumberSequence" then
		return
			SequenceField(
				{
					Bare = true,
					Value = get,
					Mixed = mixed,
					Min = info.Min,
					Max = info.Max,
					Disabled = readOnly,
					Changed = set,
					OpenRef = setOpenPopup,
					Theme = theme,
				} :: any
			),
			getPopup()
	end

	if kind == "Color3" or kind == "BrickColor" then
		return
			ColorPicker(
				{
					Bare = true,
					Value = function()
						local value = get()
						return if typeof(value) == "BrickColor" then value.Color else value
					end,
					Mixed = mixed,
					Disabled = readOnly,
					Changed = function(color: Color3)
						set(if kind == "BrickColor" then BrickColor.new(color) else color)
					end,
					OpenRef = setOpenPopup,
					Theme = theme,
				} :: any
			),
			getPopup()
	end

	return
		Label({
			Size = UDim2.fromScale(1, 1),
			AutomaticSize = Enum.AutomaticSize.None,
			Text = function()
				return if mixed() then Constants.MixedText else describeValue(get())
			end,
			TextColor = "Muted",
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Left,
			Theme = theme,
		}),
		NO_EDITING
end

--[=[
	@within PropertyRow

	@param props PropertyRow.Props
	@return Frame
]=]
local function PropertyRow(props: Props)
	local info = props.Info
	local menuPoint = fluid.source(nil :: Vector2?)
	local row: Instance? = nil
	local numeric = getNumeric(info)
	local foldable = numeric ~= nil and #numeric.Codec.Names > 1

	local function isUnfolded(): boolean
		return foldable and props.Unfolded ~= nil and props.Unfolded()
	end

	local function toggle()
		if props.UnfoldedChanged then
			props.UnfoldedChanged(not isUnfolded())
		end
	end

	local function scrub(part: number): ((steps: number, fast: boolean) -> ())?
		if not numeric or info.Set == nil then
			return nil
		end

		return function(steps, fast)
			local amount = steps * getStep(info, numeric, part) * (if fast then FAST_FACTOR else 1)

			changePart(
				info,
				numeric,
				part,
				function(current)
					local power = 10 ^ DECIMALS
					local nextValue = math.round((current + amount) * power) / power

					return math.clamp(nextValue, info.Min or -math.huge, info.Max or math.huge)
				end
			)
		end
	end

	local function getMenu(): { MenuOption }
		local options: { MenuOption } = {}
		local value = info.Get()

		local function addCopy(text: string, icon: string, copied: string?)
			if copied and copied ~= "" then
				table.insert(
					options,
					{
						Text = text,
						Icon = icon,
						Group = "Copy",
						Activated = function()
							if row then
								clipboard.copy(copied, row)
							end
						end,
					}
				)
			end
		end

		if not isMixed(info) then
			addCopy("Copy value", "two-stacked-squares", describeValue(value))
			addCopy("Copy as Luau", "two-stacked-squares-code", if value ~= nil then toLuau(value) else nil)
		end

		addCopy("Copy name", "text-t-serif", info.Name)

		local isModified = if info.IsModified then info.IsModified() else info.Default ~= nil and value ~= info.Default
		if info.Reset or (info.Set and info.Default ~= nil) then
			table.insert(
				options,
				{
					Text = "Reset to default",
					Icon = "arrow-spin-counter-clockwise",
					Group = "Change",
					Disabled = not isModified,
					Activated = function()
						if info.Reset then
							info.Reset()
						elseif info.Set then
							info.Set(info.Default)
						end
					end,
				}
			)
		end

		if props.MenuOptions then
			for _, option in props.MenuOptions() do
				table.insert(options, option)
			end
		end

		return options
	end

	local function Menu()
		local options: { any } = {}
		for _, option in fluid.untrack(getMenu) do
			if option.Disabled then
				continue
			end

			table.insert(
				options,
				{
					Value = option,
					Text = option.Text,
					Icon = option.Icon,
					Group = option.Group,
					Shortcut = option.Shortcut,
				}
			)
		end

		return ContextMenu({
			Open = function()
				return menuPoint() ~= nil
			end,
			Point = function()
				return menuPoint() or Vector2.zero
			end,
			Options = options,
			Dismissed = function()
				menuPoint(nil)
			end,
			Activated = function(option: MenuOption)
				option.Activated()
			end,
			Theme = props.Theme,
		})
	end

	local parts: { number } = {}

	if numeric and foldable then
		for part in numeric.Codec.Names do
			table.insert(parts, part)
		end
	end

	local function isSelected(part: number): boolean
		return props.SelectedPart() == part and (props.Owner == nil or propertyRows.owner() == props.Owner)
	end

	local function selectPart(part: number)
		if props.Owner ~= nil then
			propertyRows.owner(props.Owner)
		end

		props.Activated(part)
	end

	local function fold(open: boolean)
		if open ~= isUnfolded() then
			toggle()
		end

		if not open then
			selectPart(0)
		end
	end

	local function copyValue(part: number): string?
		local isPart = part > 0 and numeric ~= nil
		local isUnclear = if isPart then isPartMixed(info, numeric :: Numeric, part) else isMixed(info)

		if isUnclear or not row then
			return nil
		end

		local value = info.Get()
		local text = describeValue(if isPart then getPart(numeric :: Numeric, value, part) else value)

		return if clipboard.copy(text, row) then text else nil
	end

	local function RowOf(part: number, editing: Editing, rowProps: any)
		local entry: propertyRows.Entry = {
			Frame = nil :: any,
			Select = function()
				selectPart(part)
			end,
			IsSelected = function()
				return isSelected(part)
			end,
			Open = editing.Open,
			Types = editing.Types,
			IsField = editing.IsField,
			Rename = props.RenameRequested,
			Copy = function()
				return copyValue(part)
			end,
			Fold = if foldable then fold else nil,
		}

		rowProps.Selected = entry.IsSelected
		rowProps.Opens = editing.Open ~= nil
		rowProps.Locked = info.Set == nil and info.Render == nil
		rowProps.Split = props.Split
		rowProps.SplitChanged = props.SplitChanged
		rowProps.MenuRequested = menuPoint
		rowProps.Theme = props.Theme

		rowProps.Pressed = function(source: GuiObject, follows: boolean)
			propertyRows.select(entry)

			if follows then
				propertyRows.press(entry, source)
			end
		end

		rowProps.Activated = function(onValue: boolean)
			local isDouble = lastClicked == entry and os.clock() - lastClickedAt < DOUBLE_CLICK

			lastClicked = if isDouble or onValue then nil else entry
			lastClickedAt = os.clock()
			propertyRows.select(entry)

			if entry.Open and (onValue or isDouble) then
				entry.Open()
			end
		end

		local view = Property(rowProps)
		entry.Frame = view
		fluid.cleanup(propertyRows.add(entry))

		return view
	end

	local function PartRow(part: number)
		local codec = (numeric :: Numeric).Codec
		local editing, setBox = trackBox(info, "Number")

		return RowOf(
			part,
			editing,
			{
				Name = codec.Names[part],
				LayoutOrder = part,
				Text = codec.Names[part],
				Nested = true,
				Scrubbed = scrub(part),
				PartEditor(info, numeric :: Numeric, part, setBox, props.Theme),
			}
		)
	end

	local editor, editing = Editor(info, props.Theme)
	return create("Frame")({
		layoutProps(props, info.Name, UDim2.fromScale(1, 0)),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		create("UIListLayout")({ SortOrder = Enum.SortOrder.LayoutOrder }),
		fluid.action(function(instance: Instance)
			row = instance
		end),
		forValues(
			function()
				return if menuPoint() then { "Menu" } else {}
			end,
			Menu
		),
		RowOf(
			0,
			editing,
			{
				Text = info.Name,
				Muted = info.Set == nil and info.Render == nil,
				Icon = if foldable then function()
						return if isUnfolded() then "chevron-small-down" else "chevron-small-right"
					end
					else nil,
				IconActivated = toggle,
				Info = if info.Action then info.Action.Icon :: any else props.Glyph,
				InfoActivated = if info.Action then info.Action.Activated else props.GlyphActivated,
				Scrubbed = if not foldable then scrub(1) else nil,
				editor,
			}
		),
		if foldable then forValues(
				function()
					return if isUnfolded() then parts else {}
				end,
				PartRow
			)
			else nil,
		childrenOf(props),
	})
end

return PropertyRow
