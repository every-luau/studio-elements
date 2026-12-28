--[=[
	@class TreeView

	Tree of anything that has children, laid out like Studio's Explorer: arrows,
	icons, indent guides, Ctrl and Shift selection, a rectangle to select several rows, a double click, a right click,
	renaming in place and dragging onto another row. Branches fold and unfold
	smoothly. Only the rows on screen are built.

	It knows nothing about instances: you say how to read an item.

	```lua
	local selected = fluid.source({})

	TreeView({
		Roots = { workspace },
		GetChildren = function(item)
			return item:GetChildren()
		end,
		GetText = function(item)
			return item.Name
		end,
		Selected = selected,
		SelectionChanged = selected,
	})
	```
]=]

const GuiService = game:GetService("GuiService")

const fluid = require("@pkg/fluid")

const CommonProps = require("@config/CommonProps")
const Constants = require("@config/Constants")
const Cursor = require("@config/Cursor")
const Motion = require("@config/Motion")
const Theme = require("@config/Theme")

const useAnimation = require("@hooks/useAnimation")
const useCursor = require("@hooks/useCursor")
const useDrag = require("@hooks/useDrag")
const useFade = require("@hooks/useFade")
const useFrame = require("@hooks/useFrame")
const useHover = require("@hooks/useHover")
const useKeys = require("@hooks/useKeys")
const usePalette = require("@hooks/usePalette")
const useTabStop = require("@hooks/useTabStop")
const forValues = require("@utils/forValues")
const getTypedKey = require("@utils/getTypedKey")
const layoutProps = require("@utils/layoutProps")
const mountWhen = require("@utils/mountWhen")
const numberNames = require("@utils/numberNames")
const resolveIcon = require("@utils/resolveIcon")
const resolveProp = require("@utils/resolveProp")
const tabStops = require("@utils/tabStops")
const textFocus = require("@utils/textFocus")

const Icon = require("@components/Icon")
const IconButton = require("@components/IconButton")
const Input = require("@components/Input")
const Label = require("@components/Label")
const Tooltip = require("@components/Tooltip")
const VirtualList = require("@components/VirtualList")

const create = fluid.create

const ROW_HEIGHT = 22
const INDENT = 16
const ICON_SIZE = 16
const ARROW_SIZE = 12
const MAX_GUIDES = 8
const DOUBLE_CLICK = 0.5
const DRAG_THRESHOLD = 6
const TYPE_DELAY = 0.8
const MENU_INSET = 24
const ACTION_SIZE = 18
const DETAIL_WIDTH = 60
const MARK_SIZE = 16
const MARK_GAP = 5
const MAX_MARKS = 3
const NAME_MARGIN = 8
const MAX_PINS = 6
const PIN_ROOM = 3
const SCROLL_MARGIN = 20
const SCROLL_SPEED = 14
const CLICK_DELAY = 0.1
const FOLD = Motion.Glide.tween :: { duration: number }

export type Icon = resolveIcon.IconLike

--[=[
	@interface Controller
	@within TreeView
	.Rename (item: any) -> ()
	.Expand (item: any, expanded: boolean) -> ()
	.IsExpanded (item: any) -> boolean
	.ScrollTo (item: any) -> ()
	.CollapseAll () -> ()
	.SelectAll () -> ()
	.Focus () -> () -- gives it the keyboard, and selects the first row when none is

	`ScrollTo` does nothing for an item whose parent is folded. `SelectAll` selects what is
	beside the selected item, then every row when that is already done.
]=]
export type Controller = {
	Rename: (item: any) -> (),
	Expand: (item: any, expanded: boolean) -> (),
	IsExpanded: (item: any) -> boolean,
	ScrollTo: (item: any) -> (),
	CollapseAll: () -> (),
	SelectAll: () -> (),
	Focus: () -> (),
}

--[=[
	@interface Mark
	@within TreeView
	.Image string
	.Color Color3
	.Text string -- what the tooltip says
	.IsInside boolean?
]=]
export type Mark = {
	Image: string,
	Color: Color3,
	Text: string,
	IsInside: boolean?,
}

--[=[
	@interface RowAction
	@within TreeView
	.Icon resolveIcon.IconLike
	.Activated (item: any) -> ()
	.IsShown ((item: any) -> boolean)?
]=]
export type RowAction = {
	Icon: Icon,
	Activated: (item: any) -> (),
	IsShown: ((item: any) -> boolean)?,
}

--[=[
	@interface Props
	@within TreeView
	.Roots CommonProps.UsedAs<{ T }>
	.GetChildren (item: T, search: string) -> { T }
	.GetText (item: T) -> string
	.GetIcon ((item: T) -> resolveIcon.IconLike?)?
	.GetDetail ((item: T) -> string?)?
	.GetMarks ((item: T) -> { Mark }?)?
	.Action RowAction?
	.Selected CommonProps.UsedAs<{ T }>?
	.SelectionChanged ((items: { T }) -> ())?
	.Expanded { T }?
	.Query CommonProps.UsedAs<string>?
	.Matches ((item: T, query: string) -> boolean)?
	.PinParents CommonProps.UsedAs<boolean>?
	.EmptyText string?
	.Activated ((item: T, byKey: boolean) -> ())?
	.MenuRequested ((item: T, point: Vector2) -> ())?
	.Renamed ((item: T, name: string) -> ())?
	.RenamedAll ((items: { T }, names: { string }) -> ())?
	.Numbering CommonProps.UsedAs<numberNames.Options>?
	.CanDrop ((items: { T }, target: T) -> boolean)?
	.Dropped ((items: { T }, target: T) -> ())?
	.Ref ((controller: Controller) -> ())?
	.Theme Theme.Palette?

	Extends `CommonProps.CommonProps`. The three `Get` functions can read sources:
	the tree follows them. Each item has to be unique in the tree.

	`Expanded` lists the items that start open. `Query` keeps the items whose text
	contains it, with their parents, and goes through every child to find them.
	`Matches` decides instead of the text, for a search of your own. `GetChildren` is
	given the search, so it can leave out what does not match.

	`GetDetail` is a muted text at the end of a row. `Action` is a button after the name
	of the row under the pointer, such as a plus that adds something to it.

	`GetMarks` puts small round pictures at the end of a row, such as the people who have it
	selected. One with `IsInside` is about something in the item: it only shows while the item
	is folded.

	`PinParents` keeps the parents of the first row in view at the top while the tree
	scrolls.

	Press beside a name, or under the last row, and drag to select every row the
	rectangle touches. With Ctrl or Shift, they join what was selected. Press on a name
	to drag the item itself.

	`Activated` is the double click, or Enter with `byKey`. `Renamed` turns renaming on,
	with F2 or `Controller.Rename`. With `RenamedAll`, renaming one of several selected
	items renames them all with a number, see `numberNames` and `Numbering`, and the others
	show their name while it is typed. `Dropped` turns dragging on, and an item can never be
	dropped into itself.

	| Key | |
	| --- | --- |
	| Up, Down, Home, End, Page Up, Page Down | move the selection, and extend it with Shift |
	| Right, Left | unfold or go to the first child, fold or go to the parent |
	| Letters | go to the next item that starts with what is typed |
	| F2, Enter, Menu | rename, activate, open the menu |

	Studio only sends the keys while the pointer is over the window.
]=]
export type Props = CommonProps.CommonProps & {
	Roots: CommonProps.UsedAs<{ any }>,
	GetChildren: (item: any, search: string) -> { any },
	GetText: (item: any) -> string,
	GetIcon: ((item: any) -> Icon?)?,
	GetDetail: ((item: any) -> string?)?,
	GetMarks: ((item: any) -> { Mark }?)?,
	Action: RowAction?,
	Selected: CommonProps.UsedAs<{ any }>?,
	SelectionChanged: ((items: { any }) -> ())?,
	Expanded: { any }?,
	Query: CommonProps.UsedAs<string>?,
	Matches: ((item: any, query: string) -> boolean)?,
	PinParents: CommonProps.UsedAs<boolean>?,
	EmptyText: string?,
	Activated: ((item: any, byKey: boolean) -> ())?,
	MenuRequested: ((item: any, point: Vector2) -> ())?,
	Renamed: ((item: any, name: string) -> ())?,
	RenamedAll: ((items: { any }, names: { string }) -> ())?,
	Numbering: CommonProps.UsedAs<numberNames.Options>?,
	CanDrop: ((items: { any }, target: any) -> boolean)?,
	Dropped: ((items: { any }, target: any) -> ())?,
	Ref: ((controller: Controller) -> ())?,
	Theme: Theme.Palette?,
}

type Node = {
	Item: any,
	Depth: number,
	Parent: Node?,
	HasChildren: boolean,
	Open: boolean,
}

type Fold = {
	Item: any,
	Opening: boolean,
	Rows: { Node },
	From: number,
	Time: number?,
}

type Sweep = { From: Vector2, To: Vector2, Base: { any } }

type Shown = { Nodes: { Node }, Edge: number, Gap: number }

--[=[
	@within TreeView

	@param props TreeView.Props
	@return Frame
]=]
local function TreeView(props: Props)
	local palette = usePalette(props.Theme)
	local setCursor = useCursor()

	local roots = resolveProp(props.Roots) :: any
	local selectedProp = resolveProp(props.Selected) :: any
	local query = resolveProp(props.Query)
	local pinParents = resolveProp(props.PinParents)
	local numbering = resolveProp(props.Numbering) :: any

	local initial: { [any]: true } = {}
	for _, item in (props.Expanded or {}) :: { any } do
		initial[item] = true
	end

	local expanded = fluid.source(initial)
	local closed = fluid.source({} :: { [any]: true })
	local sweep = fluid.source(nil :: Sweep?)
	local sweptAt = 0
	local ready = fluid.source(false)
	local renaming = fluid.source(nil :: any)
	local renamedItems = fluid.source({} :: { any })
	local typedName = fluid.source("")
	local clickedGroup: { any } = {}
	local dragged = fluid.source(nil :: { any }?)
	local dropTarget = fluid.source(nil :: any)
	local pointer = fluid.source(Vector2.zero)
	local rootPosition = fluid.source(Vector2.zero)
	local rootSize = fluid.source(Vector2.zero)
	local fold = fluid.source(nil :: Fold?)
	local progress = fluid.source(1)

	local list: VirtualList.Controller = nil :: any
	local renameBox: TextBox? = nil
	local anchorItem: any = nil
	local cursorItem: any = nil
	local root: GuiObject? = nil
	local typedText = ""
	local typedAt = 0

	local function getQuery(): string
		return fluid.read(query) or ""
	end

	local function matches(item: any, search: string): boolean
		if props.Matches then
			return props.Matches(item, search)
		end

		return string.find(string.lower(props.GetText(item)), string.lower(search), 1, true) ~= nil
	end

	local known: { [any]: Node } = {}

	local nodes = fluid.derive(function()
		local result: { Node } = {}
		local kept: { [any]: Node } = {}
		local search = getQuery()
		local open = expanded()
		local shut = closed()

		local function visit(item: any, depth: number, parent: Node?)
			local children = props.GetChildren(item, "")
			local hasChildren = #children > 0
			local isOpen = open[item] == true
			local node = known[item]

			if not node
				or node.Depth ~= depth
				or node.Parent ~= parent
				or node.HasChildren ~= hasChildren
				or node.Open ~= isOpen then
				node = table.freeze({
					Item = item,
					Depth = depth,
					Parent = parent,
					HasChildren = hasChildren,
					Open = isOpen,
				})
			end

			kept[item] = node

			table.insert(result, node)

			if node.Open then
				for _, child in children do
					visit(child, depth + 1, node)
				end
			end
		end

		local function visitMatches(item: any, depth: number, parent: Node?): boolean
			local node: Node = {
				Item = item,
				Depth = depth,
				Parent = parent,
				HasChildren = false,
				Open = not shut[item],
			}
			local position = #result + 1
			table.insert(result, node)

			for _, child in props.GetChildren(item, search) do
				if visitMatches(child, depth + 1, node) then
					node.HasChildren = true
				end
			end

			if node.HasChildren or matches(item, search) then
				if not node.Open then
					for index = #result, position + 1, -1 do
						result[index] = nil
					end
				end

				return true
			end

			table.remove(result, position)

			return false
		end

		for _, item in fluid.read(roots) do
			if search == "" then
				visit(item, 0, nil)
			else
				visitMatches(item, 0, nil)
			end
		end

		if search ~= "" then
			for _, node in result do
				table.freeze(node)
			end
		end

		known = kept

		return result
	end)

	local shown = fluid.derive(function(): Shown
		local all = nodes()
		local current = fold()
		local index: number? = nil

		if current then
			for position, node in all do
				if node.Item == current.Item then
					index = position
					break
				end
			end
		end

		if not current or not index then
			return { Nodes = all, Edge = 0, Gap = 0 }
		end

		local after = index + 1
		while all[after] and all[after].Depth > all[index].Depth do
			after += 1
		end

		local rows = if current.Opening then table.move(all, index + 1, after - 1, 1, {}) else current.Rows
		local limit = math.ceil(rootSize().Y / ROW_HEIGHT) + 1
		local count = math.min(#rows, limit)
		local visible = progress() * count
		local whole = math.ceil(visible)

		local result = table.move(all, 1, index, 1, {})
		table.move(rows, 1, whole, index + 1, result)
		table.move(all, after, #all, index + whole + 1, result)

		return { Nodes = result, Edge = index + whole, Gap = whole - visible }
	end)

	local edge = fluid.derive(function()
		return shown().Edge
	end)

	local gap = fluid.derive(function()
		return shown().Gap
	end)

	useFrame(
		function()
			return fold() ~= nil
		end,
		function()
			local current = fold()
			if not current then
				return
			end

			local started = current.Time or os.clock()
			current.Time = started

			local elapsed = math.min((os.clock() - started) / FOLD.duration, 1)
			local eased = 1 - (1 - elapsed) ^ 4
			local goal = if current.Opening then 1 else 0

			progress(current.From + (goal - current.From) * eased)

			if elapsed >= 1 then
				fold(nil)
			end
		end
	)

	local function getSwept(current: Sweep): { any }
		local rows = nodes()
		local items: { any } = {}
		local first = math.min(current.From.Y, current.To.Y) // ROW_HEIGHT + 1
		local last = math.max(current.From.Y, current.To.Y) // ROW_HEIGHT + 1

		for index = math.max(first, 1), math.min(last, #rows) do
			table.insert(items, rows[index].Item)
		end

		return items
	end

	local pins = fluid.derive(function(): { Node }
		local stack: { Node } = {}
		if not ready() or fluid.read(pinParents) ~= true then
			return stack
		end

		local rows = shown().Nodes
		local top = list.GetOffset()
		local limit = math.min(MAX_PINS, rootSize().Y // (ROW_HEIGHT * PIN_ROOM))

		while #stack < limit do
			local row = rows[(top + #stack * ROW_HEIGHT) // ROW_HEIGHT + 1]
			if not row or row.Depth <= #stack then
				break
			end

			local parent = row.Parent :: Node
			while parent.Depth > #stack do
				parent = parent.Parent :: Node
			end

			table.insert(stack, parent)
		end

		return stack
	end)

	local selection = fluid.derive(function()
		local set: { [any]: true } = {}
		local current = sweep()

		if current then
			for _, item in current.Base do
				set[item] = true
			end

			for _, item in getSwept(current) do
				set[item] = true
			end

			return set
		end

		for _, item in fluid.read(selectedProp) or {} do
			set[item] = true
		end

		return set
	end)

	local function findIndex(item: any): number?
		if item == nil then
			return nil
		end

		for index, node in nodes() do
			if node.Item == item then
				return index
			end
		end

		return nil
	end

	local function changeSelection(items: { any })
		if props.SelectionChanged then
			props.SelectionChanged(items)
		end
	end

	local function scrollTo(index: number)
		fold(nil)

		local depth = if fluid.read(pinParents) == true then nodes()[index].Depth else 0
		list.ScrollTo(index, math.min(depth, MAX_PINS) * ROW_HEIGHT)
	end

	local function getRowsUnder(item: any): { Node }
		local rows: { Node } = {}
		local index = findIndex(item)

		if not index then
			return rows
		end

		for position = index + 1, #nodes() do
			local node = nodes()[position]
			if node.Depth <= nodes()[index].Depth then
				break
			end

			table.insert(rows, node)
		end

		return rows
	end

	local function getFolding(item: any): ({ Node }, number)
		local rows = getRowsUnder(item)
		local index = findIndex(item)

		if not index then
			return rows, 0
		end

		local depth = if fluid.read(pinParents) == true then nodes()[index].Depth else 0
		local below = list.GetOffset() + (math.min(depth, MAX_PINS) + 1) * ROW_HEIGHT
		local hidden = math.clamp(below // ROW_HEIGHT - index, 0, #rows)

		return table.move(rows, hidden + 1, #rows, 1, {}), hidden * ROW_HEIGHT
	end

	local function isExpanded(item: any): boolean
		return if getQuery() == "" then expanded()[item] == true else not closed()[item]
	end

	local function setExpanded(item: any, open: boolean)
		if getQuery() ~= "" then
			local nextClosed = table.clone(closed())
			nextClosed[item] = if open then nil else true
			closed(nextClosed)

			return
		end

		if (expanded()[item] == true) == open then
			return
		end

		local previous = fold()
		local from = if previous and previous.Item == item then progress() elseif open then 0 else 1
		local rows: { Node } = {}
		local hidden = 0

		if not open then
			rows, hidden = getFolding(item)
		end

		local goal = list.GetOffset() - hidden
		local nextFold: Fold = {
			Item = item,
			Opening = open,
			Rows = rows,
			From = from,
		}

		if GuiService.ReducedMotionEnabled or getQuery() ~= "" then
			fold(nil)
		else
			progress(from)
			fold(nextFold)
		end

		local nextExpanded = table.clone(expanded())
		nextExpanded[item] = if open then true else nil
		expanded(nextExpanded)

		if hidden > 0 then
			list.ScrollBy(goal - list.GetOffset())
		end
	end

	local function getRenamed(item: any): { any }
		local items = table.clone(fluid.read(selectedProp) or {})
		if table.find(clickedGroup, item) then
			items = clickedGroup
		end

		clickedGroup = {}

		if not props.RenamedAll or #items < 2 or not table.find(items, item) then
			return {}
		end

		local order: { [any]: number } = {}
		for index, node in nodes() do
			order[node.Item] = index
		end

		for index, other in items do
			order[other] = order[other] or #nodes() + index
		end

		table.sort(
			items,
			function(first, second)
				return order[first] < order[second]
			end
		)

		return items
	end

	local function getStem(item: any): string
		local text = props.GetText(item)
		local stem = string.match(text, "^(.-)[%s_%-]*%d+$")

		return if stem and stem ~= "" then stem else text
	end

	local newNames = fluid.derive(function(): { [any]: string }
		local names: { [any]: string } = {}
		local items = renamedItems()

		if renaming() ~= nil and typedName() ~= "" then
			for index, name in numberNames(typedName(), #items, fluid.read(numbering)) do
				names[items[index]] = name
			end
		end

		return names
	end)

	local function startRenaming(item: any)
		if not props.Renamed or not findIndex(item) then
			return
		end

		local items = getRenamed(item)
		if #items > 0 then
			changeSelection(items)
		end

		renamedItems(items)
		typedName(if #items > 0 then getStem(item) else "")
		renaming(item)
		scrollTo(findIndex(item) :: number)

		task.defer(function()
			if renameBox then
				renameBox:CaptureFocus()
			end
		end)
	end

	local function click(item: any, input: InputObject)
		local isRange = input:IsModifierKeyDown(Enum.ModifierKey.Shift)
		local isToggle = input:IsModifierKeyDown(Enum.ModifierKey.Ctrl)

		local anchorIndex = if anchorItem ~= nil then findIndex(anchorItem) else nil
		local index = findIndex(item)

		cursorItem = item

		if isRange and anchorIndex and index then
			local items = {}
			for position = math.min(anchorIndex, index), math.max(anchorIndex, index) do
				table.insert(items, nodes()[position].Item)
			end

			changeSelection(items)

			return
		end

		anchorItem = item

		if not isToggle then
			changeSelection({ item })
			return
		end

		local items = table.clone(fluid.read(selectedProp) or {})
		local position = table.find(items, item)

		if position then
			table.remove(items, position)
		else
			table.insert(items, item)
		end

		changeSelection(items)
	end

	local function moveTo(index: number)
		local node = nodes()[math.clamp(index, 1, math.max(#nodes(), 1))]
		if not node then
			return
		end

		anchorItem = node.Item
		cursorItem = node.Item
		changeSelection({ node.Item })
		scrollTo(findIndex(node.Item) :: number)
	end

	local function getCursor(): number?
		local items = fluid.read(selectedProp) or {}
		local item = if cursorItem ~= nil and table.find(items, cursorItem) then cursorItem else items[#items]

		return findIndex(item)
	end

	local function extendTo(index: number)
		local goal = math.clamp(index, 1, #nodes())
		local anchor = findIndex(anchorItem) or getCursor() or goal
		local items = {}

		for position = anchor, goal, if goal < anchor then -1 else 1 do
			table.insert(items, nodes()[position].Item)
		end

		anchorItem = nodes()[anchor].Item
		cursorItem = nodes()[goal].Item
		changeSelection(items)
		scrollTo(goal)
	end

	local function selectAll()
		local rows = nodes()
		local cursor = getCursor()
		local parent = if cursor then rows[cursor].Parent else nil
		local beside: { any } = {}
		local all: { any } = {}
		local isDone = true

		for index, node in rows do
			all[index] = node.Item

			if node.Parent == parent then
				table.insert(beside, node.Item)
				isDone = isDone and selection()[node.Item] == true
			end
		end

		changeSelection(if isDone then all else beside)
	end

	local function find(typed: string)
		local now = os.clock()
		local isNew = now - typedAt > TYPE_DELAY

		typedText = if isNew then string.lower(typed) else typedText .. string.lower(typed)
		typedAt = now

		local rows = nodes()
		local start = (getCursor() or 0) - (if isNew then 0 else 1)

		for offset = 1, #rows do
			local index = (start + offset - 1) % #rows + 1
			local text = string.lower(props.GetText(rows[index].Item))

			if string.sub(text, 1, #typedText) == typedText then
				moveTo(index)
				return
			end
		end
	end

	local function requestMenu(index: number)
		if props.MenuRequested then
			local top = (index - 1) * ROW_HEIGHT - list.GetOffset()
			local room = math.max(rootSize().Y - ROW_HEIGHT, 0)

			props.MenuRequested(
				nodes()[index].Item,
				rootPosition() + Vector2.new(MENU_INSET, math.clamp(top, 0, room) + ROW_HEIGHT)
			)
		end
	end

	local function getGoal(key: Enum.KeyCode, cursor: number?): number?
		local page = math.max(rootSize().Y // ROW_HEIGHT - 1, 1)

		if key == Enum.KeyCode.Home then
			return 1
		elseif key == Enum.KeyCode.End then
			return #nodes()
		elseif key == Enum.KeyCode.Down then
			return if cursor then cursor + 1 else 1
		elseif key == Enum.KeyCode.Up then
			return if cursor then cursor - 1 else 1
		elseif key == Enum.KeyCode.PageDown then
			return (cursor or 1) + page
		elseif key == Enum.KeyCode.PageUp then
			return (cursor or 1) - page
		end

		return nil
	end

	local function handleKey(key: Enum.KeyCode, input: InputObject): boolean
		if renaming() ~= nil or #nodes() == 0 then
			return false
		end

		local isShifted = input:IsModifierKeyDown(Enum.ModifierKey.Shift)
		local index = getCursor()
		local goal = getGoal(key, index)

		if goal then
			if isShifted then
				extendTo(goal)
			else
				moveTo(goal)
			end

			return true
		end

		if index then
			local node = nodes()[index]
			local item = node.Item

			if key == Enum.KeyCode.Right then
				if node.HasChildren and not node.Open then
					setExpanded(item, true)
				elseif node.HasChildren then
					moveTo(index + 1)
				end

				return true
			elseif key == Enum.KeyCode.Left then
				if node.HasChildren and node.Open then
					setExpanded(item, false)
				elseif node.Parent then
					moveTo(findIndex(node.Parent.Item) :: number)
				end

				return true
			elseif key == Enum.KeyCode.F2 then
				startRenaming(item)
				return true
			elseif key == Enum.KeyCode.Menu then
				requestMenu(index)
				return true
			elseif key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter then
				if props.Activated then
					props.Activated(item, true)
				end

				return true
			end
		end

		if input:IsModifierKeyDown(Enum.ModifierKey.Ctrl) or input:IsModifierKeyDown(Enum.ModifierKey.Meta) then
			return false
		end

		local typed = getTypedKey(key, isShifted)
		if typed and typed ~= "" then
			find(typed)
		end

		return typed ~= nil
	end

	local function takeFocus()
		if not getCursor() and #nodes() > 0 then
			moveTo(1)
		end
	end

	local bindKeys = useKeys(function(key, input)
		if root and not tabStops.getRoot(root) and not textFocus.isBusy() then
			handleKey(key, input)
		end
	end)

	local bindTab = useTabStop({
		Holds = true,
		TakesKeys = true,
		Focus = takeFocus,
		Keys = handleKey,
	})

	local function canDrop(items: { any }, node: Node): boolean
		local ancestor: Node? = node
		while ancestor do
			if table.find(items, ancestor.Item) then
				return false
			end

			ancestor = ancestor.Parent
		end

		return not props.CanDrop or props.CanDrop(items, node.Item)
	end

	local function getNodeAt(position: Vector2): Node?
		local pin = pins()[(position.Y - rootPosition().Y) // ROW_HEIGHT + 1]
		return pin or shown().Nodes[list.IndexAt(position)]
	end

	local function toContent(position: Vector2): Vector2
		return position - rootPosition() + Vector2.new(0, list.GetOffset())
	end

	local function startSweep(position: Vector2, input: InputObject)
		local isAdding = input:IsModifierKeyDown(Enum.ModifierKey.Ctrl)
			or input:IsModifierKeyDown(Enum.ModifierKey.Shift)
		local point = toContent(position)

		pointer(position)
		sweep({ From = point, To = point, Base = if isAdding then table.clone(fluid.read(selectedProp) or {}) else {} })
	end

	local function moveSweep(position: Vector2)
		local current = sweep()
		pointer(position)

		if current then
			sweep({ From = current.From, To = toContent(position), Base = current.Base })
		end
	end

	local function endSweep()
		local current = sweep()
		sweep(nil)

		if not current then
			return
		end

		sweptAt = os.clock()

		local items = table.clone(current.Base)
		for _, item in getSwept(current) do
			if not table.find(items, item) then
				table.insert(items, item)
			end
		end

		anchorItem = items[#items]
		changeSelection(items)
	end

	useFrame(
		function()
			return sweep() ~= nil or dragged() ~= nil
		end,
		function(deltaTime)
			local position = pointer()
			local top = rootPosition().Y + #pins() * ROW_HEIGHT + SCROLL_MARGIN
			local bottom = rootPosition().Y + rootSize().Y - SCROLL_MARGIN
			local beyond = math.min(position.Y - top, 0) + math.max(position.Y - bottom, 0)

			if beyond == 0 then
				return
			end

			list.ScrollBy(beyond * SCROLL_SPEED * deltaTime)

			if sweep() then
				moveSweep(position)
			end
		end
	)

	local function updateDropTarget(position: Vector2)
		local items = dragged()
		local node = if list.Contains(position) then getNodeAt(position) else nil

		pointer(position)
		dropTarget(if items and node and canDrop(items, node) then node.Item else nil)
	end

	fluid.effect(function()
		setCursor(
			if not dragged() then nil elseif dropTarget() ~= nil then Cursor.ClosedHand else Cursor.Forbidden,
			true
		)
	end)

	if props.Ref then
		props.Ref({
			Rename = startRenaming,
			Expand = setExpanded,
			IsExpanded = isExpanded,
			ScrollTo = function(item)
				local index = findIndex(item)
				if index then
					scrollTo(index)
				end
			end,
			CollapseAll = function()
				fold(nil)
				expanded({})
				closed({})
			end,
			SelectAll = selectAll,
			Focus = function()
				tabStops.focus(root)
				takeFocus()
			end,
		})
	end

	local function Row(getNode: () -> Node?, getIndex: () -> number)
		local hovering, bindHover = useHover()
		local pressedItem: any = nil
		local pressedAt = Vector2.zero
		local pressedInput: InputObject? = nil
		local isOnName = true
		local lastItem: any = nil
		local lastClick = 0
		local lastGroup: { any } = {}

		local function getItem(): any
			local node = getNode()
			return if node then node.Item else nil
		end

		local function isSelected(): boolean
			local item = getItem()
			return item ~= nil and selection()[item] == true
		end

		local function getLeft(): number
			local node = getNode()
			return if node then node.Depth * INDENT else 0
		end

		local getIcon = fluid.derive(function(): Icon?
			local item = getItem()
			return if item ~= nil and props.GetIcon then props.GetIcon(item) else nil
		end)

		local selectedFade = useFade(isSelected, getItem)
		local hoverFade = useFade(
			function()
				return hovering() and not dragged() and not sweep()
			end,
			getItem
		)

		local dropFade = useFade(
			function()
				local target = dropTarget()
				return target ~= nil and target == getItem()
			end,
			getItem
		)

		local rotation = useAnimation(
			function()
				local node = getNode()
				return if node and node.Open then 0 else -90
			end,
			Motion.Snappy,
			getItem
		)

		local textSize = fluid.source(Vector2.zero)

		local function getTextColor(): Color3
			return palette().Text
		end

		local function getTextLeft(): number
			return getLeft() + INDENT + (if props.GetIcon then ICON_SIZE + 8 else 2)
		end

		local _, bindDrag = useDrag({
			Enabled = function()
				return props.Dropped ~= nil or props.SelectionChanged ~= nil
			end,
			Began = function(position, input)
				pressedItem = getItem()
				pressedAt = position
				pressedInput = input
				isOnName = position.X - rootPosition().X < getTextLeft() + textSize().X + NAME_MARGIN
			end,
			Moved = function(position)
				if sweep() then
					moveSweep(position)
					return
				end

				if not isOnName or not props.Dropped then
					if not isOnName
						and props.SelectionChanged
						and pressedInput
						and (position - pressedAt).Magnitude > DRAG_THRESHOLD then
						startSweep(pressedAt, pressedInput)
						moveSweep(position)
					end

					return
				end

				if not dragged() and pressedItem ~= nil and (position - pressedAt).Magnitude > DRAG_THRESHOLD then
					local items = fluid.read(selectedProp) or {}
					dragged(if table.find(items, pressedItem) then table.clone(items) else { pressedItem })
				end

				if dragged() then
					updateDropTarget(position)
				end
			end,
			Ended = function()
				endSweep()

				local items = dragged()
				local target = dropTarget()

				pressedItem = nil
				dragged(nil)
				dropTarget(nil)

				if items and target ~= nil and props.Dropped then
					props.Dropped(items, target)
				end
			end,
		})

		local deepest = 0
		local depths = fluid.source({} :: { number })

		fluid.effect(function()
			local node = getNode()
			local depth = if node then math.min(node.Depth, MAX_GUIDES) else 0

			if depth > deepest then
				deepest = depth

				local shownDepths: { number } = {}
				for index = 1, depth do
					shownDepths[index] = index
				end

				depths(shownDepths)
			end
		end)

		local function Guide(depth: number)
			return create("Frame")({
				Name = "Guide",
				Position = UDim2.fromOffset((depth - 1) * INDENT + INDENT / 2, 0),
				Size = UDim2.new(0, 1, 1, 0),
				BackgroundColor3 = function()
					return palette().Border
				end,
				BorderSizePixel = 0,
				Visible = function()
					local node = getNode()
					return node ~= nil and node.Depth >= depth
				end,
				BackgroundTransparency = function()
					return selectedFade()
				end,
			})
		end

		local function getDetail(): string
			local item = getItem()
			return if item ~= nil and props.GetDetail then props.GetDetail(item) or "" else ""
		end

		local getMarks = fluid.derive(function(): { Mark }
			local node = getNode()
			local shownMarks: { Mark } = {}

			for _, mark in if node and props.GetMarks then props.GetMarks(node.Item) or {} else {} do
				if #shownMarks < MAX_MARKS and not (mark.IsInside and (node :: Node).Open) then
					table.insert(shownMarks, mark)
				end
			end

			return shownMarks
		end)

		local function MarkPicture(mark: Mark, order: () -> number)
			local transparency = if mark.IsInside then 0.5 else 0

			return create("ImageLabel")({
				Name = "Mark",
				LayoutOrder = order,
				Size = UDim2.fromOffset(MARK_SIZE, MARK_SIZE),
				BackgroundColor3 = mark.Color,
				BackgroundTransparency = transparency,
				Image = mark.Image,
				ImageTransparency = transparency,
				create("UICorner")({ CornerRadius = UDim.new(0.5, 0) }),
				create("UIStroke")({ Color = mark.Color, Thickness = 1.5, Transparency = transparency }),
				Tooltip({ Text = mark.Text, Theme = props.Theme }),
			})
		end

		local function Marks()
			return create("Frame")({
				Name = "Marks",
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.new(1, -8, 0, 0),
				Size = UDim2.fromScale(0, 1),
				AutomaticSize = Enum.AutomaticSize.X,
				BackgroundTransparency = 1,
				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					SortOrder = Enum.SortOrder.LayoutOrder,
					VerticalAlignment = Enum.VerticalAlignment.Center,
					Padding = UDim.new(0, MARK_GAP),
				}),
				forValues(getMarks, MarkPicture),
			})
		end

		local function ActionButton()
			local action = props.Action :: RowAction
			return IconButton({
				Name = "Action",
				AnchorPoint = Vector2.new(0, 0.5),
				Position = function()
					return UDim2.new(0, getTextLeft() + textSize().X + 6, 0.5, 0)
				end,
				Size = UDim2.fromOffset(ACTION_SIZE, ACTION_SIZE),
				Icon = action.Icon,
				IconSize = 14,
				IconColor = getTextColor,
				Visible = function()
					local item = getItem()
					return item ~= nil
						and hovering()
						and not dragged()
						and renaming() ~= item
						and (not action.IsShown or action.IsShown(item))
				end,
				Activated = function()
					local item = getItem()
					if item ~= nil then
						action.Activated(item)
					end
				end,
				Theme = props.Theme,
			})
		end

		return create("TextButton")({
			Name = "Item",
			Position = function()
				local isMoved = edge() > 0 and getIndex() > edge()
				return UDim2.fromOffset(0, if isMoved then -gap() * ROW_HEIGHT else 0)
			end,
			Size = function()
				return UDim2.fromScale(1, if edge() > 0 and getIndex() == edge() then 1 - gap() else 1)
			end,
			BackgroundColor3 = function()
				return palette().RowHover
			end,
			BackgroundTransparency = function()
				return 1 - hoverFade()
			end,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Text = "",
			AutoButtonColor = false,
			Activated = function(input: InputObject)
				local item = getItem()
				if item == nil or dragged() or sweep() or os.clock() - sweptAt < CLICK_DELAY then
					return
				end

				local now = os.clock()
				if lastItem == item and now - lastClick < DOUBLE_CLICK then
					lastItem = nil
					clickedGroup = lastGroup

					if props.Activated then
						props.Activated(item, false)
					end

					return
				end

				lastItem = item
				lastClick = now
				lastGroup = table.clone(fluid.read(selectedProp) or {})
				clickedGroup = {}
				click(item, input)
			end,
			MouseButton2Up = function(x: number, y: number)
				local item = getItem()
				if item == nil or not props.MenuRequested then
					return
				end

				if not isSelected() then
					anchorItem = item
					changeSelection({ item })
				end

				props.MenuRequested(item, Vector2.new(x, y))
			end,
			bindHover,
			bindDrag,
			create("Frame")({
				Name = "Body",
				Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
				BackgroundTransparency = 1,
				create("Frame")({
					Name = "Selection",
					ZIndex = 0,
					Size = UDim2.fromScale(1, 1),
					BackgroundColor3 = function()
						return palette().Selection
					end,
					BackgroundTransparency = function()
						return 1 - selectedFade()
					end,
					BorderSizePixel = 0,
				}),
				forValues(depths, Guide),
				mountWhen(
					function()
						return dropFade() > 0
					end,
					function()
						return create("UIStroke")({
							Color = function()
								return palette().Selected
							end,
							Transparency = function()
								return 1 - dropFade()
							end,
							ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
							BorderStrokePosition = Enum.BorderStrokePosition.Inner,
						})
					end
				),
				if props.Action then mountWhen(hovering, ActionButton) else nil,
				if props.GetMarks then mountWhen(
						function()
							return #getMarks() > 0
						end,
						Marks
					)
					else nil,
				if props.GetDetail then Label({
						Name = "Detail",
						AnchorPoint = Vector2.new(1, 0),
						Position = UDim2.new(1, -8, 0, 0),
						Size = UDim2.new(0, DETAIL_WIDTH, 1, 0),
						AutomaticSize = Enum.AutomaticSize.None,
						Text = getDetail,
						TextColor = "Muted",
						TextXAlignment = Enum.TextXAlignment.Right,
						Theme = props.Theme,
					})
					else nil,
				create("TextButton")({
					Name = "Arrow",
					Position = function()
						return UDim2.fromOffset(getLeft(), 0)
					end,
					Size = UDim2.new(0, INDENT, 1, 0),
					BackgroundTransparency = 1,
					Text = "",
					AutoButtonColor = false,
					Visible = function()
						local node = getNode()
						return node ~= nil and node.HasChildren
					end,
					Activated = function()
						local node = getNode()
						if node then
							setExpanded(node.Item, not node.Open)
						end
					end,
					create("ImageLabel")({
						Name = "Glyph",
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.fromScale(0.5, 0.5),
						Size = UDim2.fromOffset(ARROW_SIZE, ARROW_SIZE),
						BackgroundTransparency = 1,
						Image = Constants.ChevronIcon,
						ImageColor3 = getTextColor,
						Rotation = rotation,
					}),
				}),
				if props.GetIcon then Icon({
						AnchorPoint = Vector2.new(0, 0.5),
						Position = function()
							return UDim2.new(0, getLeft() + INDENT + 2, 0.5, 0)
						end,
						Icon = getIcon,
						IconSize = ICON_SIZE,
						Color = getTextColor,
						Theme = props.Theme,
					})
					else nil,
				Label({
					Name = "Text",
					Position = function()
						return UDim2.fromOffset(getTextLeft(), 0)
					end,
					Size = function()
						local reserved = (if props.Action and hovering() then ACTION_SIZE + 6 else 0)
							+ (if getDetail() ~= "" then DETAIL_WIDTH else 0)
							+ #getMarks() * (MARK_SIZE + MARK_GAP)

						return UDim2.new(1, -getTextLeft() - 4 - reserved, 1, 0)
					end,
					AutomaticSize = Enum.AutomaticSize.None,
					Text = function()
						local item = getItem()
						return if item ~= nil then newNames()[item] or props.GetText(item) else ""
					end,
					TextColor = getTextColor,
					TextTruncate = Enum.TextTruncate.AtEnd,
					TextXAlignment = Enum.TextXAlignment.Left,
					Visible = function()
						local item = getItem()
						return item == nil or renaming() ~= item
					end,
					Theme = props.Theme,
					fluid.changed("TextBounds", textSize),
				}),
			}),
		})
	end

	local function PinnedRow(index: number)
		local getNode = fluid.derive(function(): Node?
			return pins()[index]
		end)

		return create("Frame")({
			Name = "Pin",
			Position = UDim2.fromOffset(0, (index - 1) * ROW_HEIGHT),
			Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
			BackgroundColor3 = function()
				return palette().Background
			end,
			BorderSizePixel = 0,
			Visible = function()
				return getNode() ~= nil
			end,
			mountWhen(
				function()
					return getNode() ~= nil
				end,
				function()
					return Row(
						getNode,
						function()
							return 0
						end
					)
				end
			),
		})
	end

	local function PinnedRows()
		local rows = {}
		for index = 1, MAX_PINS do
			rows[index] = PinnedRow(index)
		end

		return create("Frame")({
			Name = "Pins",
			Size = function()
				return UDim2.fromOffset(if ready() then list.GetWidth() else 0, #pins() * ROW_HEIGHT)
			end,
			BackgroundTransparency = 1,
			ZIndex = 3,
			Visible = function()
				return #pins() > 0
			end,
			rows,
			create("Frame")({
				Name = "Line",
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, 1),
				BackgroundColor3 = function()
					return palette().Border
				end,
				BorderSizePixel = 0,
			}),
		})
	end

	local function EmptyArea()
		local pressedAt = Vector2.zero
		local pressedInput: InputObject? = nil

		local _, bindDrag = useDrag({
			Began = function(position, input)
				pressedAt = position
				pressedInput = input
			end,
			Moved = function(position)
				if sweep() then
					moveSweep(position)
				elseif pressedInput and (position - pressedAt).Magnitude > DRAG_THRESHOLD then
					startSweep(pressedAt, pressedInput)
					moveSweep(position)
				end
			end,
			Ended = endSweep,
		})

		return create("TextButton")({
			Name = "EmptyArea",
			Position = UDim2.fromScale(0, 1),
			Size = function()
				return UDim2.new(1, 0, 0, math.max(rootSize().Y - #shown().Nodes * ROW_HEIGHT, 0))
			end,
			BackgroundTransparency = 1,
			Text = "",
			AutoButtonColor = false,
			Activated = function()
				if not sweep() and os.clock() - sweptAt >= CLICK_DELAY then
					changeSelection({})
				end
			end,
			bindDrag,
		})
	end

	local function Rectangle()
		local function getCorners(): (Vector2, Vector2)
			local current = sweep()
			if not current then
				return Vector2.zero, Vector2.zero
			end

			return current.From:Min(current.To), current.From:Max(current.To)
		end

		return create("Frame")({
			Name = "Rectangle",
			Position = function()
				local first = getCorners()
				return UDim2.fromOffset(first.X, first.Y)
			end,
			Size = function()
				local first, last = getCorners()
				return UDim2.fromOffset(last.X - first.X, last.Y - first.Y)
			end,
			BackgroundColor3 = function()
				return palette().Selected
			end,
			BackgroundTransparency = 0.8,
			BorderSizePixel = 0,
			ZIndex = 4,
			Visible = function()
				return sweep() ~= nil
			end,
			create("UIStroke")({
				Color = function()
					return palette().Selected
				end,
			}),
		})
	end

	local function RenameField()
		local function getLeft(): number
			local index = findIndex(renaming())
			return if index then nodes()[index].Depth * INDENT + INDENT + ICON_SIZE + 4 else 0
		end

		return Input(
			{
				Name = "Rename",
				ZIndex = 3,
				Position = function()
					return UDim2.fromOffset(getLeft(), ((findIndex(renaming()) or 1) - 1) * ROW_HEIGHT + 1)
				end,
				Size = function()
					return UDim2.new(1, -getLeft() - 4, 0, ROW_HEIGHT - 2)
				end,
				Visible = function()
					return renaming() ~= nil
				end,
				Value = function()
					local item = renaming()
					if item == nil then
						return ""
					end

					return if #renamedItems() > 0 then getStem(item) else props.GetText(item)
				end,
				Changed = function(text: string)
					if #renamedItems() > 0 then
						typedName(text)
					end
				end,
				SelectOnFocus = true,
				Theme = props.Theme,
				Ref = function(box: TextBox)
					renameBox = box
				end,
				Committed = function(text: string, enterPressed: boolean)
					local item = renaming()
					local items = renamedItems()

					if item ~= nil and #items > 0 then
						if props.RenamedAll and text ~= "" and (enterPressed or text ~= getStem(item)) then
							props.RenamedAll(items, numberNames(text, #items, fluid.read(numbering)))
						end

						return
					end

					if item ~= nil and props.Renamed and text ~= "" and text ~= props.GetText(item) then
						props.Renamed(item, text)
					end
				end,
				FocusChanged = function(focused: boolean)
					if not focused then
						renaming(nil)
						renamedItems({})
					end
				end,
			} :: any
		)
	end

	local function getDraggedText(): string
		local items = dragged()
		if not items or #items == 0 then
			return ""
		end

		return if #items == 1 then props.GetText(items[1]) else `{#items} items`
	end

	return create("Frame")({
		layoutProps(props, "TreeView", UDim2.fromScale(1, 1)),
		Active = true,
		BackgroundTransparency = 1,
		bindKeys,
		bindTab,
		fluid.action(function(instance: Instance)
			root = instance :: GuiObject
		end),
		fluid.changed("AbsolutePosition", rootPosition),
		fluid.changed("AbsoluteSize", rootSize),
		VirtualList(
			{
				Items = function()
					return shown().Nodes
				end,
				RowHeight = ROW_HEIGHT,
				Trim = function()
					return gap() * ROW_HEIGHT
				end,
				EmptyText = props.EmptyText or "Nothing to show",
				Render = Row,
				Theme = props.Theme,
				Ref = function(controller)
					list = controller
					ready(true)
				end,
				if props.Renamed then RenameField() else nil,
				if props.SelectionChanged then {
						EmptyArea(),
						mountWhen(
							function()
								return sweep() ~= nil
							end,
							Rectangle
						),
					}
					else nil,
			} :: any
		),
		PinnedRows(),
		create("Frame")({
			Name = "Dragged",
			Position = function()
				local position = pointer() - rootPosition()
				return UDim2.fromOffset(position.X + 14, position.Y + 8)
			end,
			AutomaticSize = Enum.AutomaticSize.X,
			Size = UDim2.fromOffset(0, ROW_HEIGHT),
			BackgroundColor3 = function()
				return palette().Surface
			end,
			BorderSizePixel = 0,
			ZIndex = 5,
			Visible = function()
				return dragged() ~= nil
			end,
			create("UIStroke")({
				Color = function()
					return palette().Border
				end,
			}),
			create("UIPadding")({
				PaddingLeft = UDim.new(0, 6),
				PaddingRight = UDim.new(0, 6),
			}),
			Label({
				Size = UDim2.fromScale(0, 1),
				AutomaticSize = Enum.AutomaticSize.X,
				Text = getDraggedText,
				Theme = props.Theme,
			}),
		}),
	})
end

return TreeView
