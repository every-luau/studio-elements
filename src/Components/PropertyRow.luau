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
const forValues = require("@utils/forValues")
const formatNumber = require("@utils/formatNumber")
const layoutProps = require("@utils/layoutProps")
const normalizeOptions = require("@utils/normalizeOptions")
const numericCodecs = require("@utils/numericCodecs")
const resolveIcon = require("@utils/resolveIcon")
const toLuau = require("@utils/toLuau")

const AnchorPointField = require("@components/AnchorPointField")
const Checkbox = require("@components/Checkbox")
const ColorPicker = require("@components/ColorPicker")
const ContextMenu = require("@components/ContextMenu")
const Dropdown = require("@components/Dropdown")
const Input = require("@components/Input")
const InstancePicker = require("@components/InstancePicker")
const Label = require("@components/Label")
const NumericInput = require("@components/NumericInput")
const Property = require("@components/Property")
const SequenceField = require("@components/SequenceField")
const VectorInput = require("@components/VectorInput")

const create = fluid.create

const ANCHOR_POINT = "AnchorPoint"
const MIXED_PRECISION = 1000
const DECIMALS = 3
const SCALE_STEP = 0.05
const FAST_FACTOR = 10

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
	.IsAnchor boolean?
	.IsMixed ((pick: ((value: any) -> any)?) -> boolean)?
	.Update ((change: (value: any) -> any) -> ())?
	.Render (() -> any)?
	.Default any
	.IsModified (() -> boolean)?
	.Reset (() -> ())?

	Without `Set` the row is read only. The editor follows the type that `Get`
	returns when the row is built: booleans, strings, numbers, vectors, `UDim2`,
	`CFrame` (its position), colors, sequences and enums have one, anything else is
	shown as text. `Options` makes it a dropdown, `ClassName` a picker for an
	instance of that class, `IsAnchor` a grid of nine points for a `Vector2` (a
	property named `AnchorPoint` has it on its own), and `Render` replaces it.

	A row can stand for several values. `IsMixed` tells whether they differ, or
	whether what `pick` takes from each one does. `Update` applies `change` to
	each value, so that editing X leaves every Y where it is; without it, the
	result for `Get` goes to `Set`.

	`Default` is the value the row starts from, for the search `modified` of
	`PropertyGrid`. `IsModified` answers instead of comparing with it. `Reset`
	puts the default back; with `Default` it is not needed.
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
	IsAnchor: boolean?,
	IsMixed: ((pick: ((value: any) -> any)?) -> boolean)?,
	Update: ((change: (value: any) -> any) -> ())?,
	Render: (() -> any)?,
	Default: any,
	IsModified: (() -> boolean)?,
	Reset: (() -> ())?,
}

--[=[
	@interface MenuOption
	@within PropertyRow
	.Text string
	.Icon string?
	.Activated () -> ()
]=]
export type MenuOption = { Text: string, Icon: string?, Activated: () -> () }

--[=[
	@interface Props
	@within PropertyRow
	.Info PropertyInfo
	.SelectedPart () -> number?
	.Activated (part: number) -> ()
	.Split CommonProps.UsedAs<number>?
	.SplitChanged ((split: number) -> ())?
	.Unfolded (() -> boolean)?
	.UnfoldedChanged ((unfolded: boolean) -> ())?
	.Glyph CommonProps.UsedAs<resolveIcon.IconLike>?
	.GlyphActivated (() -> ())?
	.MenuOptions (() -> { MenuOption })?
	.Theme Theme.Palette?

	A part is the number of a row under this one, such as 2 for Y, and 0 is the row
	itself. `Glyph` is a small button at the end of the name, shown when the pointer
	is over the row.

	A right click on the name opens a menu that copies the value, as text or as Luau
	code, and puts the default back. `MenuOptions` adds lines to it. The name of a
	number can also be dragged sideways to change it.
]=]
export type Props = CommonProps.CommonProps & {
	Info: PropertyInfo,
	SelectedPart: () -> number?,
	Activated: (part: number) -> (),
	Split: CommonProps.UsedAs<number>?,
	SplitChanged: ((split: number) -> ())?,
	Unfolded: (() -> boolean)?,
	UnfoldedChanged: ((unfolded: boolean) -> ())?,
	Glyph: CommonProps.UsedAs<resolveIcon.IconLike>?,
	GlyphActivated: (() -> ())?,
	MenuOptions: (() -> { MenuOption })?,
	Theme: Theme.Palette?,
}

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

local function describe(value: any): string
	if value == nil then
		return ""
	end

	local codec = numericCodecs[typeof(value)]
	if codec then
		local texts: { string } = {}
		for index, part in codec.Unpack(value) do
			texts[index] = formatNumber(part, DECIMALS)
		end

		return string.format(codec.Format, table.unpack(texts))
	end

	if typeof(value) == "EnumItem" then
		return value.Name
	elseif typeof(value) == "Color3" then
		return `#{string.upper(value:ToHex())}`
	end

	if typeof(value) == "Instance" then
		local ok, name = pcall(function()
			return value.Name
		end)

		return if ok then name else ""
	end

	return if typeof(value) == "Font" then string.match(value.Family, "([^/]+)%.json$") or value.Family
		else tostring(value)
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

local function NumericEditor(info: PropertyInfo, numeric: Numeric, theme: Theme.Palette?)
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
			Theme = theme,
		} :: any
	)
end

local function PartEditor(info: PropertyInfo, numeric: Numeric, part: number, theme: Theme.Palette?)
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
			Theme = theme,
		} :: any
	)
end

local function Editor(info: PropertyInfo, theme: Theme.Palette?): (any, (() -> ())?)
	local get = info.Get
	local readOnly = info.Set == nil
	local sample = fluid.untrack(get)
	local kind = typeof(sample)

	local function set(value: any)
		if info.Set then
			info.Set(value)
		end
	end

	local function mixed(): boolean
		return isMixed(info)
	end

	if info.Render then
		return info.Render(), nil
	end

	if info.Options or kind == "EnumItem" then
		return
			Dropdown(
				{
					Bare = true,
					Options = info.Options or enumOptions(sample.EnumType),
					Value = function()
						return if mixed() then nil else get()
					end,
					Placeholder = function()
						return if mixed() then Constants.MixedText else "none"
					end,
					Disabled = readOnly,
					Changed = set,
					Theme = theme,
				} :: any
			),
			nil
	end

	if info.ClassName then
		return
			InstancePicker(
				{
					Bare = true,
					Value = function()
						return if mixed() then nil else get()
					end,
					Placeholder = function()
						return if mixed() then Constants.MixedText else "none"
					end,
					ClassName = info.ClassName,
					Disabled = readOnly,
					Changed = set,
					Theme = theme,
				} :: any
			),
			nil
	end

	if kind == "boolean" then
		return
			Checkbox({
				Value = function(): any
					return if mixed() then "Mixed" else get()
				end,
				Disabled = readOnly,
				Activated = set,
				Theme = theme,
			}),
			function()
				set(mixed() or not get())
			end
	end

	if kind == "string" then
		local textBox: TextBox? = nil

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
					Ref = function(box: TextBox)
						textBox = box
					end,
					Theme = theme,
				} :: any
			),
			function()
				if textBox and not readOnly then
					textBox:CaptureFocus()
				end
			end
	end

	if kind == "Vector2" and (info.IsAnchor or info.Name == ANCHOR_POINT) then
		local textBox: TextBox? = nil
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
					Ref = function(box: TextBox)
						textBox = box
					end,
					Theme = theme,
				} :: any
			),
			function()
				if textBox and not readOnly then
					textBox:CaptureFocus()
				end
			end
	end

	local numeric = getNumeric(info)
	if numeric and #numeric.Codec.Names > 1 then
		local textBox: TextBox? = nil
		return
			VectorEditor(
				info,
				numeric,
				function(box)
					textBox = box
				end,
				theme
			),
			function()
				if textBox and not readOnly then
					textBox:CaptureFocus()
				end
			end
	elseif numeric then
		return NumericEditor(info, numeric, theme), nil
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
					Theme = theme,
				} :: any
			),
			nil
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
					Theme = theme,
				} :: any
			),
			nil
	end

	return
		Label({
			Size = UDim2.fromScale(1, 1),
			AutomaticSize = Enum.AutomaticSize.None,
			Text = function()
				return if mixed() then Constants.MixedText else describe(get())
			end,
			TextColor = "Muted",
			TextTruncate = Enum.TextTruncate.AtEnd,
			TextXAlignment = Enum.TextXAlignment.Left,
			Theme = theme,
		}),
		nil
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
			addCopy("Copy value", "two-stacked-squares", describe(value))
			addCopy("Copy as Luau", "two-stacked-squares-code", if value ~= nil then toLuau(value) else nil)
		end

		addCopy("Copy name", "tag", info.Name)

		local isModified = if info.IsModified then info.IsModified() else info.Default ~= nil and value ~= info.Default
		if isModified and (info.Reset or (info.Set and info.Default ~= nil)) then
			table.insert(
				options,
				{
					Text = "Reset to default",
					Icon = "arrow-rotate-left",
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
			table.insert(options, { Value = option, Text = option.Text, Icon = option.Icon })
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

	local function PartRow(part: number)
		local codec = (numeric :: Numeric).Codec
		return Property(
			{
				Name = codec.Names[part],
				LayoutOrder = part,
				Text = codec.Names[part],
				Nested = true,
				Scrubbed = scrub(part),
				MenuRequested = menuPoint,
				Split = props.Split,
				SplitChanged = props.SplitChanged,
				Selected = function()
					return props.SelectedPart() == part
				end,
				Activated = function()
					props.Activated(part)
				end,
				Theme = props.Theme,
				PartEditor(info, numeric :: Numeric, part, props.Theme),
			} :: any
		)
	end

	local editor, focus = Editor(info, props.Theme)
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
		Property(
			{
				Text = info.Name,
				Muted = info.Set == nil and info.Render == nil,
				Icon = if foldable then function()
						return if isUnfolded() then "chevron-small-down" else "chevron-small-right"
					end
					else nil,
				IconActivated = toggle,
				Info = props.Glyph,
				InfoActivated = props.GlyphActivated,
				Split = props.Split,
				SplitChanged = props.SplitChanged,
				Selected = function()
					return props.SelectedPart() == 0
				end,
				Activated = function()
					local wasSelected = props.SelectedPart() ~= nil
					props.Activated(0)

					if focus and (wasSelected or typeof(info.Get()) == "string") then
						focus()
					end
				end,
				Scrubbed = if not foldable then scrub(1) else nil,
				MenuRequested = menuPoint,
				Theme = props.Theme,
				editor,
			} :: any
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
