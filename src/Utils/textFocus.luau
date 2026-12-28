--[=[
	@class textFocus

	Which TextBox is being typed in, so that a list does not take its keys. `Input`
	keeps it up to date.
]=]
const RunService = game:GetService("RunService")

const SETTLE = 0.1
const NATIVE_FRAMES = 3

local current: TextBox? = nil
local startedAt = 0
local lostAt = 0

const textFocus = {}

--[=[
	@within textFocus
	@param box TextBox
	@param focused boolean
]=]
function textFocus.set(box: TextBox, focused: boolean)
	if focused then
		current = box
		startedAt = os.clock()
	elseif current == box then
		current = nil
		lostAt = os.clock()
	end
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
	box.SelectionStart = 1
	box.CursorPosition = #box.Text + 1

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
