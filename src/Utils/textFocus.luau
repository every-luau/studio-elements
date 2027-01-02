--[=[
	@class textFocus

	Which TextBox is being typed in, so that a list does not take its keys, and what was
	typed in it. `Input` keeps it up to date.

	Studio takes Ctrl + Z and Ctrl + Y for itself, even while somebody types in a plugin:
	the place changes and the text does not. When that happens, this puts the place back and
	undoes the typing.
]=]
const ChangeHistoryService = game:GetService("ChangeHistoryService")
const RunService = game:GetService("RunService")

const SETTLE = 0.1
const NATIVE_FRAMES = 3
const PAUSE = 0.5
const ECHO = 0.5

local current: TextBox? = nil
local startedAt = 0
local lostAt = 0
local history: { string } = {}
local position = 1
local typedAt = 0
local isRestoring = false
local expected = { Undo = 0, Redo = 0 }
local connections: { RBXScriptConnection } = {}
const wrapped: { [TextBox]: true } = setmetatable({}, { __mode = "k" }) :: any

const textFocus = {}

local function selectText(box: TextBox)
	const edge = if wrapped[box] then 1 else 0

	box.SelectionStart = 1 + edge
	box.CursorPosition = #box.Text + 1 - edge
end

local function goTo(nextPosition: number)
	const box = current
	if not box then
		return
	end

	position = nextPosition
	isRestoring = true
	box.Text = history[position]
	box.CursorPosition = #box.Text + 1

	task.defer(function()
		isRestoring = false
	end)
end

local function takeBack(kind: "Undo" | "Redo", opposite: "Undo" | "Redo", direction: number)
	if os.clock() < expected[kind] then
		expected[kind] = 0
		return
	end

	if not current or not current:IsFocused() or not history[position + direction] then
		return
	end

	expected[opposite] = os.clock() + ECHO

	const ok = pcall(function()
		if opposite == "Redo" then
			ChangeHistoryService:Redo()
		else
			ChangeHistoryService:Undo()
		end
	end)

	if not ok then
		expected[opposite] = 0
	end

	goTo(position + direction)
end

local function forget()
	for _, connection in connections do
		connection:Disconnect()
	end

	table.clear(connections)
end

--[=[
	@within textFocus
	@param box TextBox
	@param focused boolean
]=]
function textFocus.set(box: TextBox, focused: boolean)
	if focused then
		current = box
		startedAt = os.clock()
		history = { box.Text }
		position = 1
		typedAt = 0

		forget()
		table.insert(
			connections,
			ChangeHistoryService.OnUndo:Connect(function()
				takeBack("Undo", "Redo", -1)
			end)
		)
		table.insert(
			connections,
			ChangeHistoryService.OnRedo:Connect(function()
				takeBack("Redo", "Undo", 1)
			end)
		)
	elseif current == box then
		current = nil
		lostAt = os.clock()
		forget()
	end
end

--[=[
	@within textFocus

	Says that the first and the last character of the box are hidden line breaks, to leave
	out of what gets selected.

	@param box TextBox
]=]
function textFocus.setWrapped(box: TextBox)
	wrapped[box] = true
end

--[=[
	@within textFocus

	Remembers what was just typed. What is typed without a pause is one step.

	@param box TextBox
]=]
function textFocus.record(box: TextBox)
	if current ~= box or isRestoring or history[position] == box.Text then
		return
	end

	const isNewStep = position == 1 or os.clock() - typedAt > PAUSE
	const index = if isNewStep then position + 1 else position

	for old = #history, index, -1 do
		history[old] = nil
	end

	history[index] = box.Text
	position = index
	typedAt = os.clock()
end

--[=[
	@within textFocus

	`true` while a box holds something that was typed and not saved yet. A value that
	changes elsewhere must not write over it.

	@param box TextBox
	@return boolean
]=]
function textFocus.isDirty(box: TextBox): boolean
	return current == box and #history > 1 and box:IsFocused()
end

--[=[
	@within textFocus

	What the box held before its last change.

	@param box TextBox
	@return string
]=]
function textFocus.getText(box: TextBox): string
	return if current == box then history[position] else box.Text
end

--[=[
	@within textFocus

	Ends the typing, which saves it.

	@return boolean -- whether something was being typed
]=]
function textFocus.release(): boolean
	const box = current
	if not box or not box:IsFocused() then
		return false
	end

	box:ReleaseFocus()

	return true
end

--[=[
	@within textFocus

	Selects all the text of the box that is being typed in.

	@return boolean -- whether there is one
]=]
function textFocus.selectAll(): boolean
	const box = current
	if not box or not box:IsFocused() then
		return false
	end

	selectText(box)

	return true
end

--[=[
	@within textFocus

	`true` while a TextBox has the focus, and just after: the Enter that ends the typing
	is not meant for the list.

	@return boolean
]=]
function textFocus.isBusy(): boolean
	return (current ~= nil and current:IsFocused()) or os.clock() - lostAt < SETTLE
end

--[=[
	@within textFocus

	`true` when the box had the focus before the click that is being handled.

	@param box TextBox
	@return boolean
]=]
function textFocus.wasFocused(box: TextBox): boolean
	return current == box and box:IsFocused() and os.clock() - startedAt > SETTLE
end

--[=[
	@within textFocus

	Focuses a box with its text selected. `typed` is the key that asked for it: it
	replaces the text when the engine does not type it by itself.

	@param box TextBox
	@param typed string?
]=]
function textFocus.open(box: TextBox, typed: string?)
	const before = box.Text

	box:CaptureFocus()
	selectText(box)

	if not typed then
		return
	end

	task.spawn(function()
		for _ = 1, NATIVE_FRAMES do
			RunService.Heartbeat:Wait()
		end

		if box:IsFocused() and box.Text == before then
			box.Text = typed
			box.CursorPosition = #typed + 1
		end
	end)
end

return table.freeze(textFocus)
