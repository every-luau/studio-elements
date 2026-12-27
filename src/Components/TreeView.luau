--[=[
	@class TreeView

	Tree of anything that has children, laid out like Studio's Explorer: arrows,
	icons, indent guides, Ctrl and Shift selection, a double click, a right click,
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
const forValues = require("@utils/forValues")
const layoutProps = require("@utils/layoutProps")
const mountWhen = require("@utils/mountWhen")
const resolveIcon = require("@utils/resolveIcon")
const resolveProp = require("@utils/resolveProp")

const Icon = require("@components/Icon")
const IconButton = require("@components/IconButton")
const Input = require("@components/Input")
const Label = require("@components/Label")
const VirtualList = require("@components/VirtualList")

const create = fluid.create

const ROW_HEIGHT = 22
const INDENT = 16
const ICON_SIZE = 16
const ARROW_SIZE = 12
const MAX_GUIDES = 8
const DOUBLE_CLICK = 0.35
const DRAG_THRESHOLD = 6
const FOLD_TIME = 0.2
const ACTION_SIZE = 18
const DETAIL_WIDTH = 60

export type Icon = resolveIcon.IconLike

--[=[
	@interface Controller
	@within TreeView
	.Rename (item: any) -> ()
	.Expand (item: any, expanded: boolean) -> ()
	.ScrollTo (item: any) -> ()
	.CollapseAll () -> ()

	`ScrollTo` does nothing for an item whose parent is folded.
]=]
export type Controller = {
	Rename: (item: any) -> (),
	Expand: (item: any, expanded: boolean) -> (),
	ScrollTo: (item: any) -> (),
	CollapseAll: () -> (),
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
	.Action RowAction?
	.Selected CommonProps.UsedAs<{ T }>?
	.SelectionChanged ((items: { T }) -> ())?
	.Expanded { T }?
	.Query CommonProps.UsedAs<string>?
	.Matches ((item: T, query: string) -> boolean)?
	.EmptyText string?
	.Activated ((item: T) -> ())?
	.MenuRequested ((item: T, point: Vector2) -> ())?
	.Renamed ((item: T, name: string) -> ())?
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

	`Activated` is the double click. `Renamed` turns renaming on, with F2 or
	`Controller.Rename`. `Dropped` turns dragging on, and an item can never be
	dropped into itself. The arrow keys move the selection while the pointer is
	over the tree.
]=]
export type Props = CommonProps.CommonProps & {
	Roots: CommonProps.UsedAs<{ any }>,
	GetChildren: (item: any, search: string) -> { any },
	GetText: (item: any) -> string,
	GetIcon: ((item: any) -> Icon?)?,
	GetDetail: ((item: any) -> string?)?,
	Action: RowAction?,
	Selected: CommonProps.UsedAs<{ any }>?,
	SelectionChanged: ((items: { any }) -> ())?,
	Expanded: { any }?,
	Query: CommonProps.UsedAs<string>?,
	Matches: ((item: any, query: string) -> boolean)?,
	EmptyText: string?,
	Activated: ((item: any) -> ())?,
	MenuRequested: ((item: any, point: Vector2) -> ())?,
	Renamed: ((item: any, name: string) -> ())?,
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
	Time: number,
}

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

	local initial: { [any]: true } = {}
	for _, item in (props.Expanded or {}) :: { any } do
		initial[item] = true
	end

	local expanded = fluid.source(initial)
	local renaming = fluid.source(nil :: any)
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
			local node: Node = { Item = item, Depth = depth, Parent = parent, HasChildren = false, Open = true }
			local position = #result + 1
			table.insert(result, node)

			for _, child in props.GetChildren(item, search) do
				if visitMatches(child, depth + 1, node) then
					node.HasChildren = true
				end
			end

			if node.HasChildren or matches(item, search) then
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
		while current.Opening and all[after] and all[after].Depth > all[index].Depth do
			after += 1
		end

		local rows = if current.Opening then table.move(all, index + 1, after - 1, 1, {}) else current.Rows
		local limit = math.ceil(rootSize().Y / ROW_HEIGHT) + 1
		local visible = progress() * math.min(#rows, limit)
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

			local elapsed = math.min((os.clock() - current.Time) / FOLD_TIME, 1)
			local eased = 1 - (1 - elapsed) ^ 3
			local goal = if current.Opening then 1 else 0

			progress(current.From + (goal - current.From) * eased)

			if elapsed >= 1 then
				fold(nil)
			end
		end
	)

	local selection = fluid.derive(function()
		local set: { [any]: true } = {}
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
		list.ScrollTo(index)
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

	local function setExpanded(item: any, open: boolean)
		if (expanded()[item] == true) == open then
			return
		end

		local previous = fold()
		local from = if previous and previous.Item == item then progress() elseif open then 0 else 1
		local nextFold: Fold = {
			Item = item,
			Opening = open,
			Rows = if open then {} else getRowsUnder(item),
			From = from,
			Time = os.clock(),
		}

		if open and not GuiService.ReducedMotionEnabled then
			progress(from)
			fold(nextFold)
		else
			fold(nil)
		end

		local nextExpanded = table.clone(expanded())
		nextExpanded[item] = if open then true else nil
		expanded(nextExpanded)

		if not open and not GuiService.ReducedMotionEnabled then
			progress(from)
			fold(nextFold)
		end
	end

	local function startRenaming(item: any)
		if not props.Renamed or not findIndex(item) then
			return
		end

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
		changeSelection({ node.Item })
		scrollTo(findIndex(node.Item) :: number)
	end

	local bindKeys = useKeys(function(key)
		local current = fluid.read(selectedProp) or {}
		local item = current[#current]
		local index = if item ~= nil then findIndex(item) else nil

		if renaming() ~= nil or not index then
			return
		end

		local node = nodes()[index]

		if key == Enum.KeyCode.Down then
			moveTo(index + 1)
		elseif key == Enum.KeyCode.Up then
			moveTo(index - 1)
		elseif key == Enum.KeyCode.Right then
			if node.HasChildren and not node.Open then
				setExpanded(item, true)
			elseif node.HasChildren then
				moveTo(index + 1)
			end
		elseif key == Enum.KeyCode.Left then
			if node.HasChildren and node.Open and getQuery() == "" then
				setExpanded(item, false)
			elseif node.Parent then
				moveTo(findIndex(node.Parent.Item) :: number)
			end
		elseif key == Enum.KeyCode.F2 then
			startRenaming(item)
		elseif key == Enum.KeyCode.Return and props.Activated then
			props.Activated(item)
		end
	end)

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

	local function updateDropTarget(position: Vector2)
		local items = dragged()
		local node = if list.Contains(position) then shown().Nodes[list.IndexAt(position)] else nil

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
			ScrollTo = function(item)
				local index = findIndex(item)
				if index then
					scrollTo(index)
				end
			end,
			CollapseAll = function()
				fold(nil)
				expanded({})
			end,
		})
	end

	local function Row(getNode: () -> Node?, getIndex: () -> number)
		local hovering, bindHover = useHover()
		local pressedItem: any = nil
		local pressedAt = Vector2.zero
		local lastItem: any = nil
		local lastClick = 0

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
				return hovering() and not dragged()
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
			Motion.Glide,
			getItem
		)

		local getOpacity = fluid.derive(function(): number
			return if getIndex() == edge() then math.clamp(1 - gap() * 2, 0, 1) else 1
		end)

		local textSize = fluid.source(Vector2.zero)

		local function getTransparency(): number
			return 1 - getOpacity()
		end

		local function getTextColor(): Color3
			return palette().Text:Lerp(Color3.new(1, 1, 1), selectedFade())
		end

		local _, bindDrag = useDrag({
			Enabled = function()
				return props.Dropped ~= nil
			end,
			Began = function(position)
				pressedItem = getItem()
				pressedAt = position
			end,
			Moved = function(position)
				if not dragged() and pressedItem ~= nil and (position - pressedAt).Magnitude > DRAG_THRESHOLD then
					local items = fluid.read(selectedProp) or {}
					dragged(if table.find(items, pressedItem) then table.clone(items) else { pressedItem })
				end

				if dragged() then
					updateDropTarget(position)
				end
			end,
			Ended = function()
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
					return 1 - (1 - selectedFade()) * getOpacity()
				end,
			})
		end

		local function getTextLeft(): number
			return getLeft() + INDENT + (if props.GetIcon then ICON_SIZE + 8 else 2)
		end

		local function getDetail(): string
			local item = getItem()
			return if item ~= nil and props.GetDetail then props.GetDetail(item) or "" else ""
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
				return UDim2.fromOffset(0, if getIndex() > edge() then -gap() * ROW_HEIGHT else 0)
			end,
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = function()
				return palette().RowHover
			end,
			BackgroundTransparency = function()
				return 1 - hoverFade() * getOpacity()
			end,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Text = "",
			AutoButtonColor = false,
			Activated = function(input: InputObject)
				local item = getItem()
				if item == nil or dragged() then
					return
				end

				click(item, input)

				local now = os.clock()
				if lastItem == item and now - lastClick < DOUBLE_CLICK then
					lastItem = nil

					if props.Activated then
						props.Activated(item)
					end

					return
				end

				lastItem = item
				lastClick = now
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
				Name = "Selection",
				ZIndex = 0,
				Size = UDim2.fromScale(1, 1),
				BackgroundColor3 = function()
					return palette().Accent
				end,
				BackgroundTransparency = function()
					return 1 - selectedFade() * getOpacity()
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
			if props.GetDetail then Label({
					Name = "Detail",
					AnchorPoint = Vector2.new(1, 0),
					Position = UDim2.new(1, -8, 0, 0),
					Size = UDim2.new(0, DETAIL_WIDTH, 1, 0),
					AutomaticSize = Enum.AutomaticSize.None,
					Text = getDetail,
					TextColor = "Muted",
					TextTransparency = getTransparency,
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
					if node and getQuery() == "" then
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
					ImageTransparency = getTransparency,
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
					Transparency = getTransparency,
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

					return UDim2.new(1, -getTextLeft() - 4 - reserved, 1, 0)
				end,
				AutomaticSize = Enum.AutomaticSize.None,
				Text = function()
					local item = getItem()
					return if item ~= nil then props.GetText(item) else ""
				end,
				TextColor = getTextColor,
				TextTransparency = getTransparency,
				TextTruncate = Enum.TextTruncate.AtEnd,
				TextXAlignment = Enum.TextXAlignment.Left,
				Visible = function()
					local item = getItem()
					return item == nil or renaming() ~= item
				end,
				Theme = props.Theme,
				if props.Action then fluid.changed("TextBounds", textSize) else nil,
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
					return if item ~= nil then props.GetText(item) else ""
				end,
				SelectOnFocus = true,
				Theme = props.Theme,
				Ref = function(box: TextBox)
					renameBox = box
				end,
				Committed = function(text: string)
					local item = renaming()
					if item ~= nil and props.Renamed and text ~= "" and text ~= props.GetText(item) then
						props.Renamed(item, text)
					end
				end,
				FocusChanged = function(focused: boolean)
					if not focused then
						renaming(nil)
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
		fluid.changed("AbsolutePosition", rootPosition),
		fluid.changed("AbsoluteSize", rootSize),
		VirtualList(
			{
				Items = function()
					return shown().Nodes
				end,
				RowHeight = ROW_HEIGHT,
				EmptyText = props.EmptyText or "Nothing to show",
				Render = Row,
				Theme = props.Theme,
				Ref = function(controller)
					list = controller
				end,
				if props.Renamed then RenameField() else nil,
			} :: any
		),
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
