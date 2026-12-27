--[=[
	@class PropertyGrid

	A whole Properties panel from a list of descriptions: rows grouped in sections
	that fold, each with the editor that suits its value. Drag the line between the
	names and the values to share the room, in all the sections at once. A vector or
	a `UDim2` unfolds into one row per number, and a pinned row also shows at the very top.

	```lua
	PropertyGrid({
		Properties = {
			{ Name = "Speed", Category = "Motion", Min = 0, Get = speed, Set = speed },
			{ Name = "Easing", Category = "Motion", Options = { "Linear", "Quad" }, Get = easing, Set = easing },
		},
	})
	```
]=]

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Theme = require("@config/Theme")

const childrenOf = require("@utils/childrenOf")
const compareValue = require("@utils/compareValue")
const forValues = require("@utils/forValues")
const layoutProps = require("@utils/layoutProps")
const matchQuery = require("@utils/matchQuery")
const parseQuery = require("@utils/parseQuery")
const resolveProp = require("@utils/resolveProp")

const Label = require("@components/Label")
const PropertyRow = require("@components/PropertyRow")
const ScrollFrame = require("@components/ScrollFrame")
const Section = require("@components/Section")

const create = fluid.create

const DEFAULT_CATEGORY = "Data"
const PINNED_CATEGORY = "Pinned"
const EMPTY_HEIGHT = 40
const DEFAULT_SPLIT = 0.5
const EMPTY_ORDER = 500_000
const FOOTER_ORDER = 1_000_000
const FILTERS = { "is" }
const WORD_FILTERS = { modified = true, mixed = true }

export type PropertyInfo = PropertyRow.PropertyInfo

--[=[
	@interface Props
	@within PropertyGrid
	.Properties CommonProps.UsedAs<{ PropertyInfo }>
	.Query CommonProps.UsedAs<string>?
	.EmptyText string?
	.Pinned { string }?
	.PinnedChanged ((names: { string }) -> ())?
	.Split CommonProps.UsedAs<number>?
	.SplitChanged ((split: number) -> ())?
	.Theme Theme.Palette?

	Extends `CommonProps.CommonProps`. `Query` keeps the properties whose name
	contains it, and also understands:

	- `modified`, `mixed`: no longer the default, or different in the selection
	- `is:pinned`, `is:readonly`, `is:Vector3`: a state, or a type
	- `>10`, `= Neon`: the value, on any axis of a vector
	- `Size.X > 4`, `Color.R = 255`: the value of one property
	- `or`, `and` and parentheses, as in the Explorer of Studio

	Children are placed under the properties and scroll with them, which is the
	place for a `TagEditor` and an `AttributeEditor`.

	A `PropertyInfo` table that stays in the list keeps its row, so
	hand back the same ones when only the values change.

	Give `Pinned`, even an empty list, to let the rows be pinned: a pin shows on the
	row under the pointer. A pinned row shows in a section above all the others, and
	stays in its own section too.
	The list holds the names to start with, and `PinnedChanged` gives the new one, to
	save it.

	`Split` is the share of the names to start with (defaults to 0.5), and
	`SplitChanged` tells when it moves, to save it. Give a source to share the line
	with other rows.
]=]
export type Props = CommonProps.CommonProps & {
	Properties: CommonProps.UsedAs<{ PropertyInfo }>,
	Query: CommonProps.UsedAs<string>?,
	EmptyText: string?,
	Pinned: { string }?,
	PinnedChanged: ((names: { string }) -> ())?,
	Split: CommonProps.UsedAs<number>?,
	SplitChanged: ((split: number) -> ())?,
	Theme: Theme.Palette?,
}

--[=[
	@within PropertyGrid

	@param props PropertyGrid.Props
	@return Frame
]=]
local function PropertyGrid(props: Props)
	local properties = resolveProp(props.Properties) :: any
	local query = resolveProp(props.Query)

	local selected = fluid.source(nil :: PropertyInfo?)
	local selectedPart = fluid.source(0)
	local selectedCategory = fluid.source("")
	local unfolded = fluid.source({} :: { [string]: boolean })
	local ownSplit = fluid.source(if type(props.Split) == "number" then props.Split else DEFAULT_SPLIT)
	local split = if type(props.Split) == "function" then props.Split :: any else ownSplit
	local held = fluid.source(nil :: PropertyInfo?)
	local folded = fluid.source({} :: { [string]: boolean })
	local pinned = fluid.source(props.Pinned or {})

	local parsed = fluid.derive(function()
		return { Query = parseQuery(fluid.read(query) or "", FILTERS) }
	end)

	local function isPinned(info: PropertyInfo): boolean
		return table.find(pinned(), info.Name) ~= nil
	end

	local function is(info: PropertyInfo, name: string): boolean
		if name == "modified" then
			if info.IsModified then
				return info.IsModified()
			end

			return info.Default ~= nil and info.Get() ~= info.Default
		elseif name == "mixed" then
			return info.IsMixed ~= nil and info.IsMixed()
		elseif name == "pinned" then
			return isPinned(info)
		elseif name == "readonly" then
			return info.Set == nil
		end

		local value = info.Get()
		local kind = string.lower(typeof(value))

		return kind == name or (kind == "enumitem" and name == "enum")
	end

	local function test(info: PropertyInfo, leaf: any): boolean
		if leaf.Kind == "Filter" then
			return is(info, string.lower(leaf.Value))
		end

		if leaf.Kind == "Text" then
			local text = string.lower(leaf.Text)
			return if WORD_FILTERS[text] and not leaf.Quoted then is(info, text)
				else string.find(string.lower(info.Name), text, 1, true) ~= nil
		end

		if leaf.Path == "" then
			return compareValue.testAny(info.Get(), leaf.Operator, leaf.Value)
		end

		local fields = string.split(leaf.Path, ".")
		if string.lower(table.remove(fields, 1) :: string) ~= string.lower(info.Name) then
			return false
		end

		local value = compareValue.follow(info.Get(), fields)
		return value ~= nil and compareValue.test(value, leaf.Operator, leaf.Value)
	end

	local function matches(info: PropertyInfo): boolean
		return held() == info
			or matchQuery(
				parsed().Query,
				function(leaf)
					return test(info, leaf)
				end
			)
	end

	local function getCategory(info: PropertyInfo): string
		return info.Category or DEFAULT_CATEGORY
	end

	local function togglePin(info: PropertyInfo)
		local names = table.clone(pinned())
		local index = table.find(names, info.Name)

		if index then
			table.remove(names, index)
		else
			table.insert(names, info.Name)
		end

		pinned(names)

		if props.PinnedChanged then
			props.PinnedChanged(names)
		end
	end

	local groups = fluid.derive(function()
		local result: { [string]: { PropertyInfo } } = {}

		local function add(category: string, info: PropertyInfo)
			local group = result[category] or {}

			result[category] = group
			table.insert(group, info)
		end

		for _, info: PropertyInfo in fluid.read(properties) do
			add(getCategory(info), info)

			if isPinned(info) then
				add(PINNED_CATEGORY, info)
			end
		end

		if result[PINNED_CATEGORY] then
			table.sort(
				result[PINNED_CATEGORY],
				function(first, second)
					return (table.find(pinned(), first.Name) or 0) < (table.find(pinned(), second.Name) or 0)
				end
			)
		end

		return result
	end)

	local categories = fluid.derive(function()
		local names: { string } = if groups()[PINNED_CATEGORY] then { PINNED_CATEGORY } else {}
		for _, info: PropertyInfo in fluid.read(properties) do
			local category = getCategory(info)
			if not table.find(names, category) then
				table.insert(names, category)
			end
		end

		return names
	end)

	local function hasMatches(category: string): boolean
		for _, info in groups()[category] or {} do
			if matches(info) then
				return true
			end
		end

		return false
	end

	local function isEmpty(): boolean
		for _, category in categories() do
			if hasMatches(category) then
				return false
			end
		end

		return true
	end

	local function setSplit(nextSplit: number)
		ownSplit(nextSplit)

		if props.SplitChanged then
			props.SplitChanged(nextSplit)
		end
	end

	local function Row(category: string, info: PropertyInfo, order: () -> number)
		return PropertyRow(
			{
				Info = info,
				LayoutOrder = order,
				Visible = function()
					return matches(info)
				end,
				Split = split,
				SplitChanged = setSplit,
				Unfolded = function()
					return unfolded()[info.Name] == true
				end,
				UnfoldedChanged = function(open: boolean)
					local nextUnfolded = table.clone(unfolded())
					nextUnfolded[info.Name] = open
					unfolded(nextUnfolded)
				end,
				Glyph = if props.Pinned then function()
						return if isPinned(info) then "pin-filled" else "pin"
					end
					else nil,
				GlyphActivated = function()
					togglePin(info)
				end,
				MenuOptions = if props.Pinned then function()
						local isOn = isPinned(info)
						return {
							{
								Text = if isOn then "Unpin" else "Pin to the top",
								Icon = if isOn then "pin-slash" else "pin",
								Activated = function()
									togglePin(info)
								end,
							},
						}
					end
					else nil,
				SelectedPart = function()
					return if selected() == info and selectedCategory() == category then selectedPart() else nil
				end,
				Activated = function(part: number)
					selected(info)
					selectedCategory(category)
					selectedPart(part)
				end,
				Theme = props.Theme,
				fluid.action(function(instance: Instance)
					local row = instance :: GuiObject

					fluid.cleanup(
						row.MouseEnter:Connect(function()
							held(info)
						end)
					)

					fluid.cleanup(
						row.MouseLeave:Connect(function()
							if held() == info then
								held(nil)
							end
						end)
					)
				end),
			} :: any
		)
	end

	local function Group(category: string, order: () -> number)
		return Section(
			{
				Name = category,
				LayoutOrder = order,
				Text = category,
				Visible = function()
					return hasMatches(category)
				end,
				Expanded = function()
					return not folded()[category] or (fluid.read(query) or "") ~= ""
				end,
				Selected = function()
					return selected() ~= nil and selectedCategory() == category
				end,
				Activated = function(open: boolean)
					local nextFolded = table.clone(folded())
					nextFolded[category] = not open
					folded(nextFolded)
				end,
				Theme = props.Theme,
				forValues(
					function()
						return groups()[category] or {}
					end,
					function(info, rowOrder)
						return Row(category, info, rowOrder)
					end
				),
			} :: any
		)
	end

	return create("Frame")({
		layoutProps(props, "PropertyGrid", UDim2.fromScale(1, 1)),
		BackgroundTransparency = 1,
		ScrollFrame(
			{
				Bare = true,
				Spacing = 0,
				Theme = props.Theme,
				forValues(categories, Group),
				Label({
					Name = "Empty",
					LayoutOrder = EMPTY_ORDER,
					Size = UDim2.new(1, 0, 0, EMPTY_HEIGHT),
					AutomaticSize = Enum.AutomaticSize.None,
					Text = props.EmptyText or "No properties",
					TextColor = "Muted",
					Visible = isEmpty,
					Theme = props.Theme,
				}),
				create("Frame")({
					Name = "Footer",
					LayoutOrder = FOOTER_ORDER,
					Size = UDim2.fromScale(1, 0),
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundTransparency = 1,
					create("UIListLayout")({ SortOrder = Enum.SortOrder.LayoutOrder }),
					childrenOf(props),
				}),
			} :: any
		),
	})
end

return PropertyGrid
