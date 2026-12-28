const GuiService = game:GetService("GuiService")

const fluid = require("@pkg/fluid")

const overlayStack = require("@utils/overlayStack")
const textFocus = require("@utils/textFocus")

--[=[
	@class tabStops

	What Tab goes through in a window, from top to bottom then from left to right. The
	engine has nothing for this in a plugin, so each control registers itself with
	[useTabStop], and [useTabNavigation] reads the keys for the whole window.
]=]

const LINE_HEIGHT = 10
const SETTLE = 0.1
const REVEAL_MARGIN = 4

--[=[
	@interface Stop
	@within tabStops
	.Object GuiObject
	.Focus ((isTyping: boolean) -> ())? -- Tab arrives here. `isTyping` when it left a text field
	.Activated (() -> ())? -- Enter or Space
	.Keys ((key: Enum.KeyCode, input: InputObject) -> boolean?)? -- the other keys, `true` for the ones it used
	.IsEnabled (() -> boolean)?
	.IsQuiet (() -> boolean)? -- `true` when it already shows the focus by itself
	.Holds boolean? -- what is inside is not a stop
	.Skips boolean? -- Tab does not stop here, it only takes the keys
	.TakesKeys boolean? -- it takes the keys when nothing has the focus and the mouse is over it
]=]
export type Stop = {
	Object: GuiObject,
	Focus: ((isTyping: boolean) -> ())?,
	Activated: (() -> ())?,
	Keys: ((key: Enum.KeyCode, input: InputObject) -> boolean?)?,
	IsEnabled: (() -> boolean)?,
	IsQuiet: (() -> boolean)?,
	Holds: boolean?,
	Skips: boolean?,
	TakesKeys: boolean?,
}

const stops: { [GuiObject]: Stop } = {}
const roots: { [GuiObject]: true } = {}
const current = fluid.source(nil :: Stop?)
const byKeyboard = fluid.source(false)

const tabStops = {}

local function contains(object: GuiObject, point: Vector2): boolean
	const first = object.AbsolutePosition
	const last = first + object.AbsoluteSize

	return point.X >= first.X and point.X < last.X and point.Y >= first.Y and point.Y < last.Y
end

local function isUsable(stop: Stop, root: Instance, point: Vector2?): boolean
	const object = stop.Object
	if object.AbsoluteSize.X <= 0 or object.AbsoluteSize.Y <= 0 then
		return false
	end

	local parent: Instance? = object
	while parent and parent ~= root do
		if parent:IsA("GuiObject") then
			if not parent.Visible or (point and parent.ClipsDescendants and not contains(parent, point)) then
				return false
			end

			const holder = stops[parent]
			if holder and holder ~= stop and holder.Holds then
				return false
			end
		end

		parent = parent.Parent
	end

	if parent ~= root or (stop.IsEnabled and not stop.IsEnabled()) then
		return false
	end

	return not overlayStack.isCovered(object)
end

local function list(root: Instance): { Stop }
	const found: { Stop } = {}
	const places: { [Stop]: Vector2 } = {}

	for _, stop in stops do
		if not stop.Skips and isUsable(stop, root) then
			const middle = stop.Object.AbsolutePosition.Y + stop.Object.AbsoluteSize.Y / 2

			places[stop] = Vector2.new(stop.Object.AbsolutePosition.X, math.round(middle / LINE_HEIGHT))
			table.insert(found, stop)
		end
	end

	table.sort(
		found,
		function(first, second)
			const one, two = places[first], places[second]
			return if one.Y == two.Y then one.X < two.X else one.Y < two.Y
		end
	)

	return found
end

local function findAt(root: Instance, point: Vector2, takesKeys: boolean): Stop?
	local best: Stop? = nil
	for _, stop in stops do
		const isAsked = if takesKeys then stop.TakesKeys == true else not stop.Skips
		if not isAsked or not contains(stop.Object, point) or not isUsable(stop, root, point) then
			continue
		end

		if not best or stop.Object:IsDescendantOf(best.Object) then
			best = stop
		end
	end

	return best
end

--[=[
	@within tabStops
	@param stop Stop
	@return () -> () -- takes it out
]=]
function tabStops.add(stop: Stop): () -> ()
	const object = stop.Object
	stops[object] = stop

	return function()
		if stops[object] == stop then
			stops[object] = nil
		end

		if fluid.untrack(current) == stop then
			current(nil)
		end
	end
end

--[=[
	@within tabStops

	Says that a window reads the keys for everything in it. A list then leaves them to it.

	@param root GuiObject
	@return () -> ()
]=]
function tabStops.addRoot(root: GuiObject): () -> ()
	roots[root] = true

	return function()
		roots[root] = nil
	end
end

--[=[
	@within tabStops
	@param object Instance
	@return GuiObject? -- the window that reads the keys for `object`
]=]
function tabStops.getRoot(object: Instance): GuiObject?
	for root in roots do
		if object == root or object:IsDescendantOf(root) then
			return root
		end
	end

	return nil
end

--[=[
	@within tabStops

	The stop that has the focus, and whether to draw a ring around it: like on the web, a
	click gives the focus without the ring.

	@param root GuiObject
	@return (GuiObject?, boolean)
]=]
function tabStops.getFocused(root: GuiObject): (GuiObject?, boolean)
	const stop = current()
	const isRingShown = byKeyboard()

	if not stop or not isUsable(stop, root) then
		return nil, false
	end

	return stop.Object, isRingShown and not (stop.IsQuiet and stop.IsQuiet())
end

--[=[
	@within tabStops

	Gives the focus to what is registered for `object`, without a ring.

	@param object GuiObject?
]=]
function tabStops.focus(object: GuiObject?)
	byKeyboard(false)
	current(if object then stops[object] else nil)
end

--[=[
	@within tabStops

	Scrolls the lists around `object` until it can be seen.

	@param object GuiObject
]=]
function tabStops.reveal(object: GuiObject)
	local parent = object.Parent
	while parent and parent:IsA("GuiObject") do
		if parent:IsA("ScrollingFrame") then
			const first = object.AbsolutePosition - parent.AbsolutePosition
			const last = first + object.AbsoluteSize - parent.AbsoluteWindowSize
			const canMove = parent.AbsoluteCanvasSize - parent.AbsoluteWindowSize
			const move = Vector2.new(
				if first.X < 0 then first.X - REVEAL_MARGIN else math.max(last.X, 0),
				if first.Y < 0 then first.Y else math.max(last.Y, 0)
			)

			parent.CanvasPosition = (parent.CanvasPosition + move):Max(Vector2.zero):Min(canMove:Max(Vector2.zero))
		end

		parent = parent.Parent
	end
end

--[=[
	@within tabStops

	Goes to the next stop, or to the previous one with a `direction` of -1.

	@param root GuiObject
	@param direction number
]=]
function tabStops.move(root: GuiObject, direction: number)
	fluid.untrack(function()
		const found = list(root)
		if #found == 0 then
			return
		end

		const stop = current()
		const index = if stop then table.find(found, stop) else nil
		const nextIndex = if index then (index - 1 + direction) % #found + 1 elseif direction > 0 then 1 else #found
		const nextStop = found[nextIndex]
		const isTyping = textFocus.release()

		byKeyboard(true)
		current(nextStop)

		if nextStop.Focus then
			nextStop.Focus(isTyping)
		end

		tabStops.reveal(nextStop.Object)
	end)
end

--[=[
	@within tabStops

	Tab in a text field. Studio does not say that the key was pressed, it only writes it.

	@param box TextBox
	@param direction number
]=]
function tabStops.leave(box: TextBox, direction: number)
	const root = tabStops.getRoot(box)
	if not root then
		return
	end

	local parent: Instance? = box
	while parent and parent ~= root do
		const stop = stops[parent :: any]
		if stop
			and not stop.Skips
			and fluid.untrack(function()
				return isUsable(stop, root)
			end) then
			current(stop)
			break
		end

		parent = parent.Parent
	end

	tabStops.move(root, direction)
end

--[=[
	@within tabStops

	A click: what is under it takes the focus.

	@param root GuiObject
	@param point Vector2
]=]
function tabStops.press(root: GuiObject, point: Vector2)
	fluid.untrack(function()
		byKeyboard(false)
		current(findAt(root, point, false))
	end)
end

--[=[
	@within tabStops
	@param root GuiObject
	@param key Enum.KeyCode
	@param input InputObject
]=]
function tabStops.sendKey(root: GuiObject, key: Enum.KeyCode, input: InputObject)
	fluid.untrack(function()
		const hasModifier = input:IsModifierKeyDown(Enum.ModifierKey.Ctrl)
			or input:IsModifierKeyDown(Enum.ModifierKey.Alt)
			or input:IsModifierKeyDown(Enum.ModifierKey.Meta)

		if hasModifier or GuiService.MenuIsOpen or os.clock() - overlayStack.getClosedAt() < SETTLE then
			return
		end

		if key == Enum.KeyCode.Tab then
			tabStops.move(root, if input:IsModifierKeyDown(Enum.ModifierKey.Shift) then -1 else 1)
			return
		end

		if textFocus.isBusy() then
			return
		end

		const focused = current()
		const point = Vector2.new(input.Position.X, input.Position.Y)
		const isFocused = focused ~= nil and (byKeyboard() or focused.Holds == true) and isUsable(focused, root)
		const under = findAt(root, point, true)
		const stop = if isFocused then focused else under

		if not stop or (stop.Keys and stop.Keys(key, input)) then
			return
		end

		const isEnter = key == Enum.KeyCode.Return or key == Enum.KeyCode.KeypadEnter or key == Enum.KeyCode.Space

		if key == Enum.KeyCode.Escape then
			tabStops.focus(nil)
		elseif isEnter and stop.Activated then
			byKeyboard(true)
			stop.Activated()
		elseif not isEnter and under and under ~= stop and under.Keys then
			under.Keys(key, input)
		end
	end)
end

return table.freeze(tabStops)
