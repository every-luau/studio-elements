--[=[
	@class propertyRows

	The rows of the property lists on screen. It lets a press go from one row to another,
	the keys move the selection, and one list at a time hold it.
]=]
const RunService = game:GetService("RunService")
const UserInputService = game:GetService("UserInputService")

const fluid = require("@pkg/fluid")

const FIRST_PRINTABLE = 33
const LAST_PRINTABLE = 126
const FIRST_KEYPAD = 256
const LAST_KEYPAD = 270

--[=[
	@interface Entry
	@within propertyRows
	.Frame GuiObject
	.Select () -> ()
	.IsSelected () -> boolean
	.Open ((typed: string?) -> ())?
	.Types ("Text" | "Number")?
	.Fold ((open: boolean) -> ())?

	`Open` starts the editor of the row, and `Types` says what can be typed right away.
]=]
export type Entry = {
	Frame: GuiObject,
	Select: () -> (),
	IsSelected: () -> boolean,
	Open: ((typed: string?) -> ())?,
	Types: ("Text" | "Number")?,
	Fold: ((open: boolean) -> ())?,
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

local function getTyped(key: Enum.KeyCode, input: InputObject): string?
	const code = key.Value
	const isKeypad = code >= FIRST_KEYPAD and code <= LAST_KEYPAD
	if not isKeypad and (code < FIRST_PRINTABLE or code > LAST_PRINTABLE) then
		return nil
	end

	const text = UserInputService:GetStringForKeyCode(key)
	return if input:IsModifierKeyDown(Enum.ModifierKey.Shift) then string.upper(text) else string.lower(text)
end

--[=[
	@within propertyRows
	@param entry Entry
	@return () -> () -- takes the row out
]=]
function propertyRows.add(entry: Entry): () -> ()
	entries[entry] = true

	return function()
		entries[entry] = nil
	end
end

--[=[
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
		if contains(entry.Frame, point) and isShown(entry.Frame, gui, point) then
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
			found.Select()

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

	Gives a key to the selected row of a list: the arrows move and unfold, Enter and
	Space open, Escape deselects, and a character starts typing.

	@param root GuiObject
	@param key Enum.KeyCode
	@param input InputObject
	@param reveal (frame: GuiObject) -> () -- scrolls to a row
]=]
function propertyRows.sendKey(root: GuiObject, key: Enum.KeyCode, input: InputObject, reveal: (frame: GuiObject) -> ())
	if input:IsModifierKeyDown(Enum.ModifierKey.Ctrl)
		or input:IsModifierKeyDown(Enum.ModifierKey.Alt)
		or input:IsModifierKeyDown(Enum.ModifierKey.Meta) then
		return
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
		return
	end

	const selected = rows[index]

	if key == Enum.KeyCode.Up or key == Enum.KeyCode.Down then
		const nextRow = rows[index + (if key == Enum.KeyCode.Down then 1 else -1)]
		if nextRow then
			nextRow.Select()
			reveal(nextRow.Frame)
		end

		return
	end

	if key == Enum.KeyCode.Left or key == Enum.KeyCode.Right then
		if selected.Fold then
			selected.Fold(key == Enum.KeyCode.Right)
		end

		return
	end

	if key == Enum.KeyCode.Escape then
		owner(nil)
		return
	end

	if not selected.Open then
		return
	end

	if key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter or key == Enum.KeyCode.Space then
		selected.Open()
		return
	end

	const typed = if selected.Types then getTyped(key, input) else nil
	const isLetter = key.Value >= Enum.KeyCode.A.Value and key.Value <= Enum.KeyCode.Z.Value

	if typed and not (selected.Types == "Number" and isLetter) then
		selected.Open(typed)
	end
end

return table.freeze(propertyRows)
