--[=[
	@class PropertyGrid

	A whole Properties panel from a list of descriptions: rows grouped in sections
	that fold, each with the editor that suits its value. Drag the line between the
	names and the values to share the room, in all the sections at once. A vector or
	a `UDim2` unfolds into one row per number, and a pinned row also shows at the very top.

	With a row selected and the pointer over the list, the arrows move the selection and
	unfold, Enter opens the editor or flips a checkbox, and typing replaces the value.

	```lua
	PropertyGrid({
		Properties = {
			{ Name = "Speed", Category = "Motion", Min = 0, Get = speed, Set = speed },
			{ Name = "Easing", Category = "Motion", Options = { "Linear", "Quad" }, Get = easing, Set = easing },
		},
	})
	```
]=]

const RunService = game:GetService("RunService")

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Theme = require("@config/Theme")

const useKeys = require("@hooks/useKeys")
const usePalette = require("@hooks/usePalette")
const useShortcuts = require("@hooks/useShortcuts")
const useTabStop = require("@hooks/useTabStop")

const batchScheduler = require("@utils/batchScheduler")
const childrenOf = require("@utils/childrenOf")
const compareValue = require("@utils/compareValue")
const forValues = require("@utils/forValues")
const layoutProps = require("@utils/layoutProps")
const matchQuery = require("@utils/matchQuery")
const overlayStack = require("@utils/overlayStack")
const parseQuery = require("@utils/parseQuery")
const propertyRows = require("@utils/propertyRows")
const resolveProp = require("@utils/resolveProp")
const studioSelectAll = require("@utils/studioSelectAll")
const tabStops = require("@utils/tabStops")
const textFocus = require("@utils/textFocus")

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
const MARGIN = 150
const BUDGET = 0.007
const ROW_COST = 0.0015
const COST_WEIGHT = 0.2
const QUIET_FRAMES = 12
const NAME_INDENT = 30
const KEY_DELAY = 0.1
const ALL = {}
const WORD_FILTERS = { modified = true, mixed = true }

export type PropertyInfo = PropertyRow.PropertyInfo

type Pending = { Mounted: fluid.Source<boolean>, IsShown: () -> boolean }

--[=[
	@interface Props
	@within PropertyGrid
	.Properties CommonProps.UsedAs<{ PropertyInfo }>
	.Query CommonProps.UsedAs<string>?
	.EmptyText string?
	.Pinned { string }?
	.PinnedChanged ((names: { string }) -> ())?
	.Copied ((text: string) -> ())?
	.MenuOptions ((info: PropertyInfo) -> { PropertyRow.MenuOption })?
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

	Only the rows on screen get their editor, a few on each frame, so that a long list
	never holds up Studio. The others follow one by one once those are there, so that a
	section unfolds with its editors.

	A `PropertyInfo` table that stays in the list keeps its row, so
	hand back the same ones when only the values change.

	Give `Pinned`, even an empty list, to let the rows be pinned: a pin shows on the
	row under the pointer. A pinned row shows in a section above all the others, and
	stays in its own section too.
	The list holds the names to start with, and `PinnedChanged` gives the new one, to
	save it.

	Ctrl+A opens the field of the selected row with all its text selected.

	Ctrl+C copies the value of the selected row, then `Copied` gets it as a text.

	`MenuOptions` adds rows to the menu of a right click on a property.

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
	Copied: ((text: string) -> ())?,
	MenuOptions: ((info: PropertyInfo) -> { PropertyRow.MenuOption })?,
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
	local palette = usePalette(props.Theme)
	local properties = resolveProp(props.Properties) :: any
	local query = resolveProp(props.Query)

	local owner = {}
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

	local function hasQuery(): boolean
		return (fluid.read(query) or "") ~= ""
	end

	local found = fluid.derive(function(): { [PropertyInfo]: boolean }
		if not hasQuery() then
			return ALL
		end

		local result: { [PropertyInfo]: boolean } = {}
		for _, info: PropertyInfo in fluid.read(properties) do
			result[info] = matchQuery(
				parsed().Query,
				function(leaf)
					return test(info, leaf)
				end
			)
		end

		return result
	end)

	local function matches(info: PropertyInfo): boolean
		return not hasQuery() or found()[info] == true or held() == info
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
		local group = groups()[category] or {}
		if not hasQuery() then
			return #group > 0
		end

		for _, info in group do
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

	local function Row(category: string, info: PropertyInfo)
		return PropertyRow(
			{
				Info = info,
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
				MenuOptions = function()
					local options = if props.MenuOptions then table.clone(props.MenuOptions(info)) else {}
					if props.Pinned then
						local isOn = isPinned(info)

						table.insert(
							options,
							{
								Text = if isOn then "Unpin" else "Pin to the top",
								Icon = if isOn then "pin-slash" else "pin",
								Group = "Pin",
								Activated = function()
									togglePin(info)
								end,
							}
						)
					end

					return options
				end,
				Owner = owner,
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

	local pending: { [GuiObject]: Pending } = {}
	local scroller: ScrollingFrame? = nil
	local stepping: RBXScriptConnection? = nil
	local quietFrames = 0
	local rowCost = ROW_COST

	local function sleep()
		if stepping then
			stepping:Disconnect()
			stepping = nil
		end
	end

	local function getWaiting(): { GuiObject }
		local waiting: { GuiObject } = {}
		local frame = scroller

		if not frame then
			return waiting
		end

		local top = frame.AbsolutePosition.Y - MARGIN
		local bottom = frame.AbsolutePosition.Y + frame.AbsoluteWindowSize.Y + MARGIN
		local positions: { [GuiObject]: number } = {}

		for slot, entry in pending do
			local position = slot.AbsolutePosition.Y
			local height = slot.AbsoluteSize.Y

			if height > 0 and position + height > top and position < bottom and entry.IsShown() then
				positions[slot] = position
				table.insert(waiting, slot)
			end
		end

		table.sort(
			waiting,
			function(first, second)
				return positions[first] < positions[second]
			end
		)

		return waiting
	end

	local function step()
		local waiting = getWaiting()

		quietFrames = if #waiting > 0 then 0 else quietFrames + 1

		local function mount(slot: GuiObject)
			local entry = pending[slot]
			pending[slot] = nil
			entry.Mounted(true)
		end

		for index = 1, math.min(#waiting, math.max(BUDGET // rowCost, 1)) do
			mount(waiting[index])
		end

		local hidden = next(pending)
		if quietFrames > QUIET_FRAMES and hidden then
			mount(hidden)
		end

		if next(pending) == nil then
			sleep()
		end
	end

	local function wake()
		quietFrames = 0

		if not stepping and next(pending) ~= nil then
			stepping = RunService.PreRender:Connect(step)
		end
	end

	fluid.cleanup(sleep)

	local function Placeholder(info: PropertyInfo)
		local current = fluid.untrack(palette)
		return create("Frame")({
			Name = "Placeholder",
			Size = UDim2.new(1, 0, 0, Constants.RowHeight),
			BackgroundColor3 = current.Background,
			BorderColor3 = current.RowLine,
			BorderSizePixel = 0,
			create("TextLabel")({
				Position = UDim2.fromOffset(NAME_INDENT, 0),
				Size = UDim2.new(0.5, -NAME_INDENT, 1, -1),
				BackgroundTransparency = 1,
				Font = Constants.Font,
				Text = info.Name,
				TextColor3 = current.Text,
				TextSize = Constants.TextSize,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = Enum.TextXAlignment.Left,
			}),
		})
	end

	local function Slot(category: string, info: PropertyInfo, order: () -> number)
		local mounted = fluid.source(false)

		local slot = create("Frame")({
			Name = info.Name,
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, Constants.RowHeight),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Visible = function()
				local isShown = matches(info)
				wake()

				return isShown
			end,
			forValues(
				function()
					return if mounted() then { "Row" } else { "Placeholder" }
				end,
				function(kind)
					if kind == "Placeholder" then
						return Placeholder(info)
					end

					local started = os.clock()
					local row = Row(category, info)

					batchScheduler.flush()
					rowCost += (os.clock() - started - rowCost) * COST_WEIGHT

					return row
				end
			),
		})

		pending[slot] = {
			Mounted = mounted,
			IsShown = function()
				return slot.Visible and (not folded()[category] or hasQuery())
			end,
		}

		fluid.cleanup(function()
			pending[slot] = nil
		end)

		wake()

		return slot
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
					return propertyRows.owner() == owner and selected() ~= nil and selectedCategory() == category
				end,
				Activated = function(open: boolean)
					local nextFolded = table.clone(folded())
					nextFolded[category] = not open
					folded(nextFolded)
					wake()
				end,
				Theme = props.Theme,
				forValues(
					function()
						return groups()[category] or {}
					end,
					function(info, rowOrder)
						return Slot(category, info, rowOrder)
					end
				),
			} :: any
		)
	end

	local root: GuiObject? = nil

	local function sendKey(key: Enum.KeyCode, input: InputObject): boolean
		return root ~= nil and propertyRows.sendKey(root, key, input)
	end

	local function copySelected()
		local text = if root then propertyRows.copy(root) else nil
		if text and props.Copied then
			props.Copied(text)
		end
	end

	local function editSelected(): boolean
		return root ~= nil and propertyRows.edit(root)
	end

	local bindKeys = useKeys(function(key, input)
		if not root or tabStops.getRoot(root) or textFocus.isBusy() then
			return
		end

		if os.clock() - overlayStack.getClosedAt() < KEY_DELAY then
			return
		end

		if not fluid.untrack(function()
			return overlayStack.isCovered(root :: any)
		end) then
			sendKey(key, input)
		end
	end)

	return create("Frame")({
		layoutProps(props, "PropertyGrid", UDim2.fromScale(1, 1)),
		BackgroundTransparency = 1,
		fluid.action(function(instance: Instance)
			root = instance :: GuiObject
		end),
		bindKeys,
		useShortcuts({ ["Ctrl+A"] = editSelected :: any, ["Ctrl+C"] = copySelected }),
		studioSelectAll.bind(editSelected),
		useTabStop({ Skips = true, TakesKeys = true, Keys = sendKey }),
		ScrollFrame(
			{
				Bare = true,
				Spacing = 0,
				Theme = props.Theme,
				Ref = function(frame: ScrollingFrame)
					scroller = frame

					fluid.cleanup(frame:GetPropertyChangedSignal("CanvasPosition"):Connect(wake))
					fluid.cleanup(frame:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(wake))
					fluid.cleanup(frame:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(wake))
				end,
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
