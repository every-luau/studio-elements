--[=[
	@class propertyRows

	The rows of the property lists on screen. It lets a press go from one row to another,
	the keys move the selection, and one list at a time hold it.
]=]
const RunService = game:GetService("RunService")
const UserInputService = game:GetService("UserInputService")

const fluid = require("@pkg/fluid")

const getTypedKey = require("@utils/getTypedKey")
const tabStops = require("@utils/tabStops")

const PAGE_ROWS = 10

--[=[
	@interface Entry
	@within propertyRows
	.Frame GuiObject
	.Select () -> ()
	.IsSelected () -> boolean
	.Open ((typed: string?) -> ())?
	.Types ("Text" | "Number")?
	.Fold ((open: boolean) -> ())?
	.Rename (() -> ())?
	.IsField boolean?
	.IsHeader boolean?

	`Open` starts the editor of the row, and `Types` says what can be typed right away.
	`IsField` is for a row edited in place: Tab goes from one to the next without leaving the
	typing. `IsHeader` is for the title of a section, which a press goes past.
]=]
export type Entry = {
	Frame: GuiObject,
	Select: () -> (),
	IsSelected: () -> boolean,
	Open: ((typed: string?) -> ())?,
	Types: ("Text" | "Number")?,
	Fold: ((open: boolean) -> ())?,
	Rename: (() -> ())?,
	Copy: (() -> string?)?,
	IsField: boolean?,
	IsHeader: boolean?,
}

const entries: { [Entry]: true } = {}
const owner = fluid.source(nil :: any)

local cancelPress: (() -> ())? = nil

const propertyRows = {}

local function contains(object: GuiObject, point: Vector2): boolean
	const first = object.AbsolutePosition
	const last = first + object.AbsoluteSize

	return point.X >= first.X and point.X < last.X and point.Y >= first.Y and point.Y < last.Y
end

local function isShown(object: GuiObject, root: Instance, point: Vector2?): boolean
	local current: Instance? = object
	while current and current ~= root do
		if current:IsA("GuiObject") then
			if not current.Visible or (point and current.ClipsDescendants and not contains(current, point)) then
				return false
			end
		end

		current = current.Parent
	end

	return current == root
end

local function pick(entry: Entry)
	entry.Select()
	tabStops.focus(entry.Frame)
end

--[=[
	@within propertyRows
	@param entry Entry
	@return () -> () -- takes the row out
]=]
function propertyRows.add(entry: Entry): () -> ()
	entries[entry] = true

	const removeStop = tabStops.add({
		Object = entry.Frame,
		Holds = not entry.IsHeader,
		Focus = function(isTyping)
			entry.Select()

			if isTyping and entry.IsField and entry.Open then
				entry.Open()
			end
		end,
		Keys = function(key, input)
			const root = tabStops.getRoot(entry.Frame)
			return root ~= nil and propertyRows.sendKey(root, key, input)
		end,
		IsQuiet = function()
			return not entry.IsHeader
		end,
	})

	return function()
		entries[entry] = nil
		removeStop()
	end
end

--[=[
	@prop owner any
	@within propertyRows

	The list that holds the selection, as a fluid value. Call it with a list to give it.
]=]
propertyRows.owner = owner

--[=[
	@within propertyRows
	@param gui Instance
	@param point Vector2
	@return Entry?
]=]
function propertyRows.find(gui: Instance, point: Vector2): Entry?
	for entry in entries do
		if not entry.IsHeader and contains(entry.Frame, point) and isShown(entry.Frame, gui, point) then
			return entry
		end
	end

	return nil
end

--[=[
	@within propertyRows

	Follows a press that began on the value of a row: the selection stays under the
	pointer, and the row it is released on opens. The row it began on opens by itself.

	@param entry Entry
	@param source GuiObject -- what was pressed
]=]
function propertyRows.press(entry: Entry, source: GuiObject)
	if cancelPress then
		cancelPress()
	end

	const gui = source:FindFirstAncestorWhichIsA("PluginGui")
	if not gui then
		return
	end

	const connections: { RBXScriptConnection } = {}
	local current = entry

	local function stop()
		cancelPress = nil

		for _, connection in connections do
			connection:Disconnect()
		end
	end

	local function follow(): Entry?
		const found = propertyRows.find(gui, gui:GetRelativeMousePosition())
		if found and found ~= current then
			current = found
			pick(found)

			if source:IsA("TextBox") then
				source:ReleaseFocus()
			end
		end

		return found
	end

	local function onEnded(input: InputObject)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
			return
		end

		const found = follow()
		stop()

		if found and found ~= entry and found.Open then
			found.Open()
		end
	end

	cancelPress = stop

	table.insert(connections, source.InputEnded:Connect(onEnded))
	table.insert(connections, UserInputService.InputEnded:Connect(onEnded))
	table.insert(connections, UserInputService.WindowFocusReleased:Connect(stop))
	table.insert(
		connections,
		RunService.PreRender:Connect(function()
			if source:IsDescendantOf(gui) then
				follow()
			else
				stop()
			end
		end)
	)
end

--[=[
	@within propertyRows

	Copies the value of the selected row to the clipboard.

	@param root GuiObject
	@return string? -- what was copied
]=]
function propertyRows.copy(root: GuiObject): string?
	for entry in entries do
		if entry.Copy and entry.IsSelected() and isShown(entry.Frame, root) then
			return entry.Copy()
		end
	end

	return nil
end

--[=[
	@within propertyRows

	Opens the field of the selected row with all its text selected.

	@param root GuiObject
	@return boolean -- whether there is one
]=]
function propertyRows.edit(root: GuiObject): boolean
	for entry in entries do
		if entry.IsField and entry.Open and entry.IsSelected() and isShown(entry.Frame, root) then
			entry.Open()
			return true
		end
	end

	return false
end

--[=[
	@within propertyRows

	Gives a key to the selected row of a list: the arrows move and unfold, Enter and
	Space open, Escape deselects, and a character starts typing.

	@param root GuiObject
	@param key Enum.KeyCode
	@param input InputObject
	@return boolean
]=]
function propertyRows.sendKey(root: GuiObject, key: Enum.KeyCode, input: InputObject): boolean
	if input:IsModifierKeyDown(Enum.ModifierKey.Ctrl)
		or input:IsModifierKeyDown(Enum.ModifierKey.Alt)
		or input:IsModifierKeyDown(Enum.ModifierKey.Meta) then
		return false
	end

	const rows: { Entry } = {}
	for entry in entries do
		if isShown(entry.Frame, root) then
			table.insert(rows, entry)
		end
	end

	table.sort(
		rows,
		function(first, second)
			return first.Frame.AbsolutePosition.Y < second.Frame.AbsolutePosition.Y
		end
	)

	local index: number? = nil
	for position, entry in rows do
		if entry.IsSelected() then
			index = position
			break
		end
	end

	if not index then
		return false
	end

	const selected = rows[index]

	const goal = if key == Enum.KeyCode.Down then index + 1
		elseif key == Enum.KeyCode.Up then index - 1
		elseif key == Enum.KeyCode.PageDown then index + PAGE_ROWS
		elseif key == Enum.KeyCode.PageUp then index - PAGE_ROWS
		elseif key == Enum.KeyCode.Home then 1
		elseif key == Enum.KeyCode.End then #rows
		else nil

	if goal then
		const nextRow = rows[math.clamp(goal, 1, #rows)]
		pick(nextRow)
		tabStops.reveal(nextRow.Frame)

		return true
	end

	if key == Enum.KeyCode.Left or key == Enum.KeyCode.Right then
		if selected.Fold then
			selected.Fold(key == Enum.KeyCode.Right)
		end

		return true
	end

	if key == Enum.KeyCode.Escape then
		owner(nil)
		tabStops.focus(nil)

		return true
	end

	if key == Enum.KeyCode.F2 and selected.Rename then
		selected.Rename()
		return true
	end

	if not selected.Open then
		return false
	end

	if key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter or key == Enum.KeyCode.Space then
		selected.Open()
		return true
	end

	if not selected.Types then
		return false
	end

	const typed = getTypedKey(key, input:IsModifierKeyDown(Enum.ModifierKey.Shift), selected.Types == "Number")
	if typed then
		selected.Open(typed)
	end

	return typed ~= nil
end

--[=[
	@within propertyRows
	@function select
	@param entry Entry

	Selects a row and gives it the keyboard.
]=]
propertyRows.select = pick

return table.freeze(propertyRows)
